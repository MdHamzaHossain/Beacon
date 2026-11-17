import '../utils/log_category.dart';
import '../utils/log_level.dart';

class LogEntry {
  final DateTime timestamp;

  final LogLevel level;
  final LogCategory category;

  final String message;

  final Object? error;
  final StackTrace? stackTrace;

  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
    this.error,
    this.stackTrace,
  });

  String get formattedTimestamp => timestamp.toIso8601String();

  @override
  String toString() {
    return '''
[$formattedTimestamp]
[${level.name.toUpperCase()}]
[${category.name.toUpperCase()}]

$message
''';
  }
}
