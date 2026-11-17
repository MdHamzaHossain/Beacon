import 'dart:developer' as developer;

import '../schemas/log_entry.dart';
import 'log_category.dart';
import 'log_level.dart';

class Logger {
  static void log({
    required LogLevel level,
    required LogCategory category,
    required String message,
    Object? error,
    StackTrace? stackTrace,
  }) {
    final entry = LogEntry(
      timestamp: DateTime.now(),
      level: level,
      category: category,
      message: message,
      error: error,
      stackTrace: stackTrace,
    );

    developer.log(
      '[${entry.category.name.toUpperCase()}] ${entry.message}',
      name: entry.level.name.toUpperCase(),
      error: entry.error,
      stackTrace: entry.stackTrace,
    );
  }

  static void debug(LogCategory category, String message) {
    log(level: LogLevel.debug, category: category, message: message);
  }

  static void info(LogCategory category, String message) {
    log(level: LogLevel.info, category: category, message: message);
  }

  static void warning(LogCategory category, String message) {
    log(level: LogLevel.warning, category: category, message: message);
  }

  static void error(
    LogCategory category,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      level: LogLevel.error,
      category: category,
      message: message,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void critical(
    LogCategory category,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      level: LogLevel.critical,
      category: category,
      message: message,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
