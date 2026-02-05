/// Application configuration constants
class AppConfig {
  AppConfig._();

  static const String appName = 'POS Mobile';
  static const String appVersion = '1.0.0';

  // Sync intervals
  static const int syncIntervalMinutes = 5;
  static const int offlineQueueRetrySeconds = 30;

  // Cache settings
  static const int productCacheMinutes = 60;
  static const int maxOfflineTransactions = 1000;

  // UI settings
  static const int searchDebounceMs = 300;
  static const int animationDurationMs = 200;

  // Tax settings
  static const double taxRate = 0.12; // 12% VAT
}
