import 'app/config/app_config.dart';
import 'bootstrap.dart';

Future<void> main() => bootstrap(
  AppConfig.fromEnvironment(environment: AppEnvironment.development),
);
