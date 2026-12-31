/// Shared date and time formatting helpers for SafeNote incident timestamps.
abstract final class DateTimeUtils {
  static const List<String> _months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Formats a date as `Dec 31, 2026`.
  static String formatDate(DateTime date) {
    return '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }

  /// Formats a time as `12:29 PM`.
  static String formatTime(DateTime date) {
    final hour12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }

  /// Formats date and time together as `Dec 31, 2026 · 12:29 PM`.
  static String formatDateTime(DateTime date) {
    return '${formatDate(date)} · ${formatTime(date)}';
  }

  /// Formats a timestamp relative to [now] (e.g., `Just now`, `15m ago`, `2d ago`).
  static String formatRelative(DateTime timestamp, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(timestamp);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
