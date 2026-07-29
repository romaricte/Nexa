import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/app/theme/theme_controller.dart';

void main() {
  test('le thème suit le système par défaut puis peut être changé', () {
    final container = ProviderContainer.test();

    expect(container.read(themeControllerProvider), ThemeMode.system);

    container.read(themeControllerProvider.notifier).useDarkTheme();

    expect(container.read(themeControllerProvider), ThemeMode.dark);
  });
}
