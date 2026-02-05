import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../utils/logger.dart';

class ConnectivityService {
  final _logger = AppLogger('ConnectivityService');
  final Connectivity _connectivity = Connectivity();
  
  StreamController<bool>? _connectionController;
  Stream<bool> get connectionStream => _connectionController!.stream;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  Future<void> init() async {
    _connectionController = StreamController<bool>.broadcast();
    
    // Check initial connection
    final result = await _connectivity.checkConnectivity();
    _updateConnectionStatus(result);

    // Listen for changes
    _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
    
    _logger.info('Connectivity service initialized');
  }

  void _updateConnectionStatus(List<ConnectivityResult> result) {
    final wasOnline = _isOnline;
    _isOnline = result.isNotEmpty && !result.contains(ConnectivityResult.none);
    
    if (wasOnline != _isOnline) {
      _logger.info('Connection status changed: ${_isOnline ? "Online" : "Offline"}');
      _connectionController?.add(_isOnline);
    }
  }

  Future<bool> checkConnection() async {
    final result = await _connectivity.checkConnectivity();
    _isOnline = result.isNotEmpty && !result.contains(ConnectivityResult.none);
    return _isOnline;
  }

  void dispose() {
    _connectionController?.close();
  }
}
