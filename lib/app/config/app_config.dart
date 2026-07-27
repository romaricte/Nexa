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
    this.supabaseUrl = '',
    this.supabasePublishableKey = '',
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

  factory AppConfig.fromEnvironment({AppEnvironment? environment}) {
    const environmentName = String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'development',
    );
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const supabasePublishableKey = String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
    );
    const legacyAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

    final base = forEnvironment(
      environment ?? AppEnvironment.fromName(environmentName),
    );
    return base.copyWith(
      supabaseUrl: supabaseUrl,
      supabasePublishableKey: supabasePublishableKey.isNotEmpty
          ? supabasePublishableKey
          : legacyAnonKey,
    );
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
  final String supabaseUrl;
  final String supabasePublishableKey;

  bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  String get label => switch (environment) {
    AppEnvironment.development => 'Développement',
    AppEnvironment.staging => 'Staging',
    AppEnvironment.production => 'Production',
  };

  AppConfig copyWith({
    String? apiBaseUrl,
    bool? enableVerboseLogs,
    String? supabaseUrl,
    String? supabasePublishableKey,
  }) {
    return AppConfig(
      environment: environment,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      enableVerboseLogs: enableVerboseLogs ?? this.enableVerboseLogs,
      supabaseUrl: supabaseUrl ?? this.supabaseUrl,
      supabasePublishableKey:
          supabasePublishableKey ?? this.supabasePublishableKey,
    );
  }
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError(
    'AppConfig doit être fourni à la racine avec une surcharge Riverpod.',
  ),
  name: 'appConfigProvider',
);
