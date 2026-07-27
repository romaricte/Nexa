import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/config/app_config.dart';
import 'core/logging/app_logger.dart';
import 'core/logging/provider_logger.dart';

Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  final logger = DeveloperAppLogger(
    minimumLevel: config.enableVerboseLogs ? LogLevel.debug : LogLevel.info,
  );

  FlutterError.onError = (details) {
    logger.error(
      'Erreur Flutter non gérée',
      error: details.exception,
      stackTrace: details.stack,
    );
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logger.error(
      'Erreur plateforme non gérée',
      error: error,
      stackTrace: stackTrace,
    );
    return true;
  };

  ErrorWidget.builder = (details) => Material(
    color: Colors.transparent,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          kDebugMode
              ? details.exceptionAsString()
              : 'Une erreur inattendue est survenue.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );

  await runZonedGuarded(
    () async {
      runApp(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            appLoggerProvider.overrideWithValue(logger),
          ],
          observers: [NexaProviderObserver(logger)],
          child: const NexaApp(),
        ),
      );
    },
    (error, stackTrace) {
      logger.error(
        'Erreur asynchrone non gérée',
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
}
