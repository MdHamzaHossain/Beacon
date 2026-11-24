/// Short "how long ago" labels for chat lists: Now, 5m, 3h, 2d, 12/04.
String timeAgo(DateTime? time) {
  if (time == null) return '';

  final diff = DateTime.now().difference(time);

  if (diff.inMinutes < 1) return 'Now';
  if (diff.inHours < 1) return '${diff.inMinutes}m';
  if (diff.inDays < 1) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';

  return '${time.day.toString().padLeft(2, '0')}/'
      '${time.month.toString().padLeft(2, '0')}';
}

/// "14:05" for message timestamps.
String clockTime(DateTime? time) {
  if (time == null) return '';

  return '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}
