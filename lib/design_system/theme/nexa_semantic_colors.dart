import 'package:flutter/material.dart';

@immutable
class NexaSemanticColors extends ThemeExtension<NexaSemanticColors> {
  const NexaSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.info,
    required this.onInfo,
  });

  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color info;
  final Color onInfo;

  static const light = NexaSemanticColors(
    success: Color(0xFF1F6B45),
    onSuccess: Colors.white,
    warning: Color(0xFF8A4F00),
    onWarning: Colors.white,
    info: Color(0xFF245EA8),
    onInfo: Colors.white,
  );

  static const dark = NexaSemanticColors(
    success: Color(0xFF79DAA5),
    onSuccess: Color(0xFF00391F),
    warning: Color(0xFFFFB95C),
    onWarning: Color(0xFF472A00),
    info: Color(0xFFA9C7FF),
    onInfo: Color(0xFF002F67),
  );

  @override
  NexaSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? info,
    Color? onInfo,
  }) {
    return NexaSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
    );
  }

  @override
  NexaSemanticColors lerp(covariant NexaSemanticColors? other, double t) {
    if (other == null) {
      return this;
    }
    return NexaSemanticColors(
      success: Color.lerp(success, other.success, t) ?? success,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t) ?? onSuccess,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      onWarning: Color.lerp(onWarning, other.onWarning, t) ?? onWarning,
      info: Color.lerp(info, other.info, t) ?? info,
      onInfo: Color.lerp(onInfo, other.onInfo, t) ?? onInfo,
    );
  }
}

extension NexaSemanticColorsX on BuildContext {
  NexaSemanticColors get semanticColors {
    return Theme.of(this).extension<NexaSemanticColors>() ??
        NexaSemanticColors.light;
  }
}
