import 'package:flutter/material.dart';

import '../../design_system/theme/nexa_semantic_colors.dart';
import '../../design_system/tokens/nexa_radii.dart';

abstract final class AppTheme {
  static const _brandColor = Color(0xFF006B57);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _brandColor,
      brightness: Brightness.light,
    );
    return _build(
      colorScheme: colorScheme,
      semanticColors: NexaSemanticColors.light,
    );
  }

  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _brandColor,
      brightness: Brightness.dark,
    );
    return _build(
      colorScheme: colorScheme,
      semanticColors: NexaSemanticColors.dark,
    );
  }

  static ThemeData _build({
    required ColorScheme colorScheme,
    required NexaSemanticColors semanticColors,
  }) {
    final base = ThemeData(useMaterial3: true, colorScheme: colorScheme);

    final controlShape = RoundedRectangleBorder(
      borderRadius: NexaRadii.mediumBorder,
    );

    return base.copyWith(
      extensions: [semanticColors],
      scaffoldBackgroundColor: colorScheme.surface,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: controlShape,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: controlShape,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: NexaRadii.mediumBorder,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: NexaRadii.mediumBorder,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: NexaRadii.mediumBorder,
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorShape: RoundedRectangleBorder(
          borderRadius: NexaRadii.mediumBorder,
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        groupAlignment: -0.85,
        labelType: NavigationRailLabelType.all,
      ),
    );
  }
}
