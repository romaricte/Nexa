import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/app/config/app_config.dart';

void main() {
  group('AppEnvironment.fromName', () {
    test('comprend les alias des environnements', () {
      expect(AppEnvironment.fromName('dev'), AppEnvironment.development);
      expect(AppEnvironment.fromName('test'), AppEnvironment.staging);
      expect(AppEnvironment.fromName('prod'), AppEnvironment.production);
    });

    test('refuse un environnement inconnu', () {
      expect(
        () => AppEnvironment.fromName('local-inconnu'),
        throwsArgumentError,
      );
    });
  });

  test('la production désactive les logs détaillés', () {
    expect(AppConfig.production.enableVerboseLogs, isFalse);
    expect(AppConfig.production.environment, AppEnvironment.production);
  });

  test('Supabase reste optionnel sans clé publiable', () {
    expect(AppConfig.development.hasSupabaseConfig, isFalse);

    final configured = AppConfig.development.copyWith(
      supabaseUrl: 'https://project.supabase.co',
      supabasePublishableKey: 'sb_publishable_example',
    );

    expect(configured.hasSupabaseConfig, isTrue);
  });
}
