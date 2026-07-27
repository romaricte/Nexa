import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppEnvironment {
  development,
  staging,
  production;

  static AppEnvironment fromName(String value) {
    return switch (value.trim().toLowerCase()) {
      'development' || 'dev' => development,
      'staging' || 'stage' || 'test' => staging,
      'production' || 'prod' => production,
      _ => throw ArgumentError.value(value, 'value', 'Environnement inconnu'),
    };
  }
}

class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.enableVerboseLogs,
  });

  static const development = AppConfig(
    environment: AppEnvironment.development,
    apiBaseUrl: 'http://localhost:54321',
    enableVerboseLogs: true,
  );

  static const staging = AppConfig(
    environment: AppEnvironment.staging,
    apiBaseUrl: 'https://staging-api.nexa.invalid',
    enableVerboseLogs: true,
  );

  static const production = AppConfig(
    environment: AppEnvironment.production,
    apiBaseUrl: 'https://api.nexa.invalid',
    enableVerboseLogs: false,
  );

  factory AppConfig.fromEnvironment() {
    const environmentName = String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'development',
    );
    return forEnvironment(AppEnvironment.fromName(environmentName));
  }

  static AppConfig forEnvironment(AppEnvironment environment) {
    return switch (environment) {
      AppEnvironment.development => development,
      AppEnvironment.staging => staging,
      AppEnvironment.production => production,
    };
  }

  final AppEnvironment environment;
  final String apiBaseUrl;
  final bool enableVerboseLogs;

  String get label => switch (environment) {
    AppEnvironment.development => 'Développement',
    AppEnvironment.staging => 'Staging',
    AppEnvironment.production => 'Production',
  };
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError(
    'AppConfig doit être fourni à la racine avec une surcharge Riverpod.',
  ),
  name: 'appConfigProvider',
);
