import 'package:logger/logger.dart' as log;

class AppLogger {
  late final log.Logger _logger;
  final String tag;

  AppLogger(this.tag) {
    _logger = log.Logger(
      printer: log.PrettyPrinter(
        methodCount: 0,
        errorMethodCount: 5,
        lineLength: 80,
        colors: true,
        printEmojis: true,
      ),
    );
  }

  void debug(String message) {
    _logger.d('[$tag] $message');
  }

  void info(String message) {
    _logger.i('[$tag] $message');
  }

  void warning(String message) {
    _logger.w('[$tag] $message');
  }

  void error(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.e('[$tag] $message', error: error, stackTrace: stackTrace);
  }
}
