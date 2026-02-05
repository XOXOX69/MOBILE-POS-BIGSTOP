import 'dart:io';

/// API configuration - Change baseUrl based on your setup
class ApiConfig {
  ApiConfig._();

  /// Base URL for API calls
  /// 
  /// For Android Emulator: http://10.0.2.2:3000
  /// For iOS Simulator: http://localhost:3000
  /// For Physical Device: http://YOUR_COMPUTER_IP:3000
  static String get baseUrl {
    // Auto-detect platform and use appropriate URL
    if (Platform.isAndroid) {
      // Check if running on emulator (simplified check)
      return 'http://10.0.2.2:3000';
    } else if (Platform.isIOS) {
      return 'http://localhost:3000';
    }
    return 'http://localhost:3000';
  }

  // API Endpoints
  static const String authLogin = '/auth/login';
  static const String authRegister = '/auth/register';
  static const String authRefresh = '/auth/refresh';

  static const String products = '/products';
  static const String transactions = '/transactions';
  static const String users = '/users';

  static const String syncCatalog = '/sync/catalog';
  static const String syncDelta = '/sync/delta';
  static const String syncTransactions = '/sync';

  static const String health = '/health';

  // Timeouts
  static const int connectTimeout = 30000; // 30 seconds
  static const int receiveTimeout = 30000;
  static const int sendTimeout = 30000;

  // Retry configuration
  static const int maxRetries = 3;
  static const int retryDelayMs = 1000;
}
