import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logging/app_logger.dart';

abstract interface class ErrorReporter {
  void capture(
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> context = const {},
  });
}

class LoggingErrorReporter implements ErrorReporter {
  const LoggingErrorReporter(this._logger);

  final AppLogger _logger;

  @override
  void capture(
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> context = const {},
  }) {
    _logger.error(
      'Erreur capturée',
      error: error,
      stackTrace: stackTrace,
      context: context,
    );
  }
}

final errorReporterProvider = Provider<ErrorReporter>(
  (ref) => LoggingErrorReporter(ref.watch(appLoggerProvider)),
  name: 'errorReporterProvider',
);
