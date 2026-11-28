abstract final class DateKeys {
  static String day(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final dayOfMonth = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$dayOfMonth';
  }

  static String today() => day(DateTime.now());

  static bool isSameDay(DateTime a, DateTime b) {
    final left = a.toLocal();
    final right = b.toLocal();
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }
}

abstract final class ScheduleTimes {
  static int? minutesOf(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return hour * 60 + minute;
  }

  /// True cuando [now] ya alcanzó la hora más [grace].
  static bool isDue(
    String hhmm,
    DateTime now, {
    Duration grace = Duration.zero,
  }) {
    final minutes = minutesOf(hhmm);
    if (minutes == null) return false;
    final current = now.hour * 60 + now.minute;
    return current >= minutes + grace.inMinutes;
  }
}
