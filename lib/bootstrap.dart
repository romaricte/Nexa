import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/config/app_config.dart';
import 'core/backend/supabase_provider.dart';
import 'core/logging/app_logger.dart';
import 'core/logging/provider_logger.dart';

Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  final logger = DeveloperAppLogger(
    minimumLevel: config.enableVerboseLogs ? LogLevel.debug : LogLevel.info,
  );

  SupabaseClient? supabaseClient;
  if (config.hasSupabaseConfig) {
    final supabase = await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
      debug: config.enableVerboseLogs,
    );
    supabaseClient = supabase.client;
    logger.info('Supabase initialisé', context: {'mode': config.label});
  } else {
    logger.warning(
      'Configuration Supabase absente : mode local de démonstration actif',
    );
  }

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
      final overrides = [
        appConfigProvider.overrideWithValue(config),
        appLoggerProvider.overrideWithValue(logger),
        if (supabaseClient != null)
          supabaseClientProvider.overrideWithValue(supabaseClient),
      ];

      runApp(
        ProviderScope(
          overrides: overrides,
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
