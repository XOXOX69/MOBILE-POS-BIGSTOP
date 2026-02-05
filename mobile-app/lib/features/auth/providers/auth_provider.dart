import 'package:flutter/material.dart';
import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/service_locator.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/logger.dart';
import '../models/user.dart';

class AuthProvider extends ChangeNotifier {
  final _logger = AppLogger('AuthProvider');
  
  User? _user;
  bool _isLoading = false;
  String? _error;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  String? get error => _error;

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final storage = ServiceLocator.get<StorageService>();
      final token = await storage.getAccessToken();
      final userData = storage.getUser();

      if (token != null && userData != null) {
        _user = User.fromJson(userData);
        _logger.info('User restored from storage: ${_user?.email}');
      }
    } catch (e) {
      _logger.error('Error checking auth status', e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final apiClient = ServiceLocator.get<ApiClient>();
      final storage = ServiceLocator.get<StorageService>();

      final response = await apiClient.post(
        ApiConfig.authLogin,
        data: {'email': email, 'password': password},
      );

      final authResponse = AuthResponse.fromJson(response.data);

      // Save token and user
      await storage.saveAccessToken(authResponse.accessToken);
      await storage.saveUser(authResponse.user.toJson());

      _user = authResponse.user;
      _logger.info('Login successful: ${_user?.email}');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _logger.error('Login failed', e);
      _error = _getErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      final storage = ServiceLocator.get<StorageService>();
      await storage.clearAuth();
      
      _user = null;
      _logger.info('Logout successful');
    } catch (e) {
      _logger.error('Logout error', e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _getErrorMessage(dynamic error) {
    if (error.toString().contains('401')) {
      return 'Invalid email or password';
    }
    if (error.toString().contains('Connection')) {
      return 'Unable to connect to server. Check your network.';
    }
    return 'An error occurred. Please try again.';
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
