import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LogLevel {
  debug(500),
  info(800),
  warning(900),
  error(1000);

  const LogLevel(this.value);

  final int value;
}

abstract interface class AppLogger {
  void debug(String message, {Map<String, Object?> context = const {}});

  void info(String message, {Map<String, Object?> context = const {}});

  void warning(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  });

  void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  });
}

class DeveloperAppLogger implements AppLogger {
  const DeveloperAppLogger({this.minimumLevel = LogLevel.debug});

  final LogLevel minimumLevel;

  @override
  void debug(String message, {Map<String, Object?> context = const {}}) {
    _write(LogLevel.debug, message, context: context);
  }

  @override
  void info(String message, {Map<String, Object?> context = const {}}) {
    _write(LogLevel.info, message, context: context);
  }

  @override
  void warning(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  }) {
    _write(
      LogLevel.warning,
      message,
      error: error,
      stackTrace: stackTrace,
      context: context,
    );
  }

  @override
  void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  }) {
    _write(
      LogLevel.error,
      message,
      error: error,
      stackTrace: stackTrace,
      context: context,
    );
  }

  void _write(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  }) {
    if (level.value < minimumLevel.value) {
      return;
    }

    developer.log(
      context.isEmpty ? message : '$message | $context',
      name: 'nexa',
      level: level.value,
      error: error,
      stackTrace: stackTrace,
    );
  }
}

final appLoggerProvider = Provider<AppLogger>(
  (ref) => const DeveloperAppLogger(
    minimumLevel: kDebugMode ? LogLevel.debug : LogLevel.info,
  ),
  name: 'appLoggerProvider',
);
