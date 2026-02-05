import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import '../utils/logger.dart';

class StorageService {
  final _logger = AppLogger('StorageService');
  final _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  late SharedPreferences _prefs;

  // Keys
  static const String _tokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userKey = 'user_data';
  static const String _lastSyncKey = 'last_sync';
  static const String _offlineQueueKey = 'offline_queue';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _logger.info('Storage service initialized');
  }

  // Auth Token Methods
  Future<void> saveAccessToken(String token) async {
    await _secureStorage.write(key: _tokenKey, value: token);
  }

  Future<String?> getAccessToken() async {
    return _secureStorage.read(key: _tokenKey);
  }

  Future<void> saveRefreshToken(String token) async {
    await _secureStorage.write(key: _refreshTokenKey, value: token);
  }

  Future<String?> getRefreshToken() async {
    return _secureStorage.read(key: _refreshTokenKey);
  }

  Future<void> clearAuth() async {
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    await _prefs.remove(_userKey);
    _logger.info('Auth data cleared');
  }

  // User Data Methods
  Future<void> saveUser(Map<String, dynamic> user) async {
    await _prefs.setString(_userKey, jsonEncode(user));
  }

  Map<String, dynamic>? getUser() {
    final userJson = _prefs.getString(_userKey);
    if (userJson != null) {
      return jsonDecode(userJson) as Map<String, dynamic>;
    }
    return null;
  }

  // Sync Methods
  Future<void> saveLastSyncTime(DateTime time) async {
    await _prefs.setString(_lastSyncKey, time.toIso8601String());
  }

  DateTime? getLastSyncTime() {
    final timeString = _prefs.getString(_lastSyncKey);
    if (timeString != null) {
      return DateTime.parse(timeString);
    }
    return null;
  }

  // Offline Queue Methods
  Future<void> saveOfflineQueue(List<Map<String, dynamic>> queue) async {
    await _prefs.setString(_offlineQueueKey, jsonEncode(queue));
  }

  List<Map<String, dynamic>> getOfflineQueue() {
    final queueJson = _prefs.getString(_offlineQueueKey);
    if (queueJson != null) {
      final List<dynamic> decoded = jsonDecode(queueJson);
      return decoded.cast<Map<String, dynamic>>();
    }
    return [];
  }

  Future<void> clearOfflineQueue() async {
    await _prefs.remove(_offlineQueueKey);
  }

  // Generic Methods
  Future<void> setString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  String? getString(String key) {
    return _prefs.getString(key);
  }

  Future<void> setBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  bool? getBool(String key) {
    return _prefs.getBool(key);
  }

  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  Future<void> clear() async {
    await _prefs.clear();
    await _secureStorage.deleteAll();
    _logger.info('All storage cleared');
  }
}
