import 'storage_service.dart';
import 'connectivity_service.dart';
import 'database_service.dart';
import '../network/api_client.dart';
import '../utils/logger.dart';

/// Service locator for dependency injection
class ServiceLocator {
  ServiceLocator._();

  static final Map<Type, dynamic> _services = {};
  static final _logger = AppLogger('ServiceLocator');

  static Future<void> init() async {
    _logger.info('Initializing services...');

    // Initialize storage first
    final storage = StorageService();
    await storage.init();
    register<StorageService>(storage);

    // Initialize connectivity
    final connectivity = ConnectivityService();
    await connectivity.init();
    register<ConnectivityService>(connectivity);

    // Initialize database
    final database = DatabaseService();
    await database.init();
    register<DatabaseService>(database);

    // Initialize API client
    final apiClient = ApiClient();
    register<ApiClient>(apiClient);

    _logger.info('All services initialized');
  }

  static void register<T>(T service) {
    _services[T] = service;
    _logger.debug('Registered service: $T');
  }

  static T get<T>() {
    final service = _services[T];
    if (service == null) {
      throw Exception('Service $T not registered');
    }
    return service as T;
  }

  static bool isRegistered<T>() {
    return _services.containsKey(T);
  }

  static void dispose() {
    // Dispose connectivity service
    if (isRegistered<ConnectivityService>()) {
      get<ConnectivityService>().dispose();
    }
    
    // Close database
    if (isRegistered<DatabaseService>()) {
      get<DatabaseService>().close();
    }

    _services.clear();
    _logger.info('All services disposed');
  }
}
