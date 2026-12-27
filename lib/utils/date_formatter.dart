/// Readable dates without an extra package:
/// "just now", "5 minutes ago", "today at 3:05 PM", "12 Mar 2026".
class DateFormatter {
  DateFormatter._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// "19 Dec 2026"
  static String date(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  /// "3:05 PM"
  static String time(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "19 Dec 2026, 3:05 PM"
  static String dateTime(DateTime d) => '${date(d)}, ${time(d)}';

  /// Short "how long ago" text for recent events.
  static String relative(DateTime d, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final diff = current.difference(d);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) {
      return diff.inMinutes == 1
          ? '1 minute ago'
          : '${diff.inMinutes} minutes ago';
    }
    final sameDay =
        d.year == current.year &&
        d.month == current.month &&
        d.day == current.day;
    if (sameDay) return 'today at ${time(d)}';
    final yesterday = current.subtract(const Duration(days: 1));
    if (d.year == yesterday.year &&
        d.month == yesterday.month &&
        d.day == yesterday.day) {
      return 'yesterday at ${time(d)}';
    }
    return 'on ${date(d)}';
  }
}
