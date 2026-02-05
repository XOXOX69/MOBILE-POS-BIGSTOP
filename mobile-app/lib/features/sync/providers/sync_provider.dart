import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/service_locator.dart';
import '../../../core/services/database_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/logger.dart';
import '../../transactions/models/transaction.dart';

class SyncProvider extends ChangeNotifier {
  final _logger = AppLogger('SyncProvider');

  bool _isSyncing = false;
  int _pendingTransactions = 0;
  DateTime? _lastSyncTime;
  String? _error;

  bool get isSyncing => _isSyncing;
  int get pendingTransactions => _pendingTransactions;
  DateTime? get lastSyncTime => _lastSyncTime;
  String? get error => _error;
  bool get hasPendingSync => _pendingTransactions > 0;

  Future<void> init() async {
    await _loadSyncStatus();
    
    // Listen for connectivity changes
    final connectivity = ServiceLocator.get<ConnectivityService>();
    connectivity.connectionStream.listen((isOnline) {
      if (isOnline) {
        _logger.info('Connection restored, triggering sync...');
        syncPendingTransactions();
      }
    });
  }

  Future<void> _loadSyncStatus() async {
    try {
      final database = ServiceLocator.get<DatabaseService>();
      final storage = ServiceLocator.get<StorageService>();

      _pendingTransactions = await database.getPendingTransactionCount();
      _lastSyncTime = storage.getLastSyncTime();

      notifyListeners();
    } catch (e) {
      _logger.error('Error loading sync status', e);
    }
  }

  Future<bool> saveTransaction(Transaction transaction) async {
    try {
      final database = ServiceLocator.get<DatabaseService>();
      final connectivity = ServiceLocator.get<ConnectivityService>();

      // Save to local database
      await database.saveOfflineTransaction({
        'localId': transaction.localId,
        'items': jsonEncode(transaction.items.map((e) => e.toJson()).toList()),
        'totalAmount': transaction.totalAmount,
        'taxAmount': transaction.taxAmount,
        'paymentMethod': transaction.paymentMethod.name.toUpperCase(),
        'status': 'PENDING',
        'createdAt': transaction.createdAt.toIso8601String(),
      });

      _pendingTransactions++;
      notifyListeners();

      // Try to sync immediately if online
      if (await connectivity.checkConnection()) {
        await syncPendingTransactions();
      }

      return true;
    } catch (e) {
      _logger.error('Error saving transaction', e);
      return false;
    }
  }

  Future<void> syncPendingTransactions() async {
    if (_isSyncing) return;

    final connectivity = ServiceLocator.get<ConnectivityService>();
    if (!await connectivity.checkConnection()) {
      _logger.info('No connection, skipping sync');
      return;
    }

    _isSyncing = true;
    _error = null;
    notifyListeners();

    try {
      final database = ServiceLocator.get<DatabaseService>();
      final apiClient = ServiceLocator.get<ApiClient>();
      final storage = ServiceLocator.get<StorageService>();

      final pendingTxs = await database.getPendingTransactions();
      _logger.info('Syncing ${pendingTxs.length} pending transactions...');

      if (pendingTxs.isEmpty) {
        _isSyncing = false;
        notifyListeners();
        return;
      }

      // Prepare offline transactions for sync
      final offlineTransactions = pendingTxs.map((tx) {
        final items = jsonDecode(tx['items'] as String) as List;
        return {
          'localId': tx['localId'],
          'items': items.map((item) => {
            'productId': item['productId'],
            'quantity': item['quantity'],
            'price': item['price'],
          }).toList(),
          'total': tx['totalAmount'],
          'paymentMethod': tx['paymentMethod'],
          'createdAt': tx['createdAt'],
          'posId': 'mobile-pos-${storage.getString('device_id') ?? 'unknown'}',
        };
      }).toList();

      // Send to backend
      final response = await apiClient.post(
        ApiConfig.syncTransactions,
        data: {
          'posId': 'mobile-pos',
          'lastSyncTimestamp': _lastSyncTime?.toIso8601String() ?? DateTime(2000).toIso8601String(),
          'offlineTransactions': offlineTransactions,
        },
      );

      // Process response
      final syncedTxs = response.data['syncedTransactions'] as List? ?? [];
      final failedTxs = response.data['failedTransactions'] as List? ?? [];

      for (final synced in syncedTxs) {
        await database.markTransactionSynced(
          synced['localId'] as String,
          synced['serverId'] as int,
        );
        _logger.info('Transaction synced: ${synced['localId']} -> ${synced['serverId']}');
      }

      for (final failed in failedTxs) {
        await database.markTransactionFailed(
          failed['localId'] as String,
          failed['error'] as String,
        );
        _logger.error('Transaction sync failed: ${failed['localId']} - ${failed['error']}');
      }

      // Update sync time
      _lastSyncTime = DateTime.now();
      await storage.saveLastSyncTime(_lastSyncTime!);

      // Reload pending count
      _pendingTransactions = await database.getPendingTransactionCount();

      _logger.info('Sync completed. ${syncedTxs.length} synced, ${failedTxs.length} failed');
    } catch (e) {
      _logger.error('Sync error', e);
      _error = 'Sync failed. Will retry when online.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> syncProducts() async {
    if (_isSyncing) return;

    final connectivity = ServiceLocator.get<ConnectivityService>();
    if (!await connectivity.checkConnection()) return;

    try {
      final apiClient = ServiceLocator.get<ApiClient>();
      final database = ServiceLocator.get<DatabaseService>();

      final since = _lastSyncTime?.toIso8601String() ?? '';
      final response = await apiClient.get(
        ApiConfig.syncDelta,
        queryParameters: {'since': since},
      );

      final products = response.data['products'] as List? ?? [];
      
      if (products.isNotEmpty) {
        await database.insertProducts(
          products.map((p) => p as Map<String, dynamic>).toList(),
        );
        _logger.info('Synced ${products.length} product updates');
      }
    } catch (e) {
      _logger.error('Product sync error', e);
    }
  }
}
