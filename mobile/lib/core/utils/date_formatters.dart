import 'package:intl/intl.dart';

class DateFormatters {
  DateFormatters._();

  static final _shortDateFmt = DateFormat('EEE, d MMM');
  static final _dayMonthFmt = DateFormat('d MMM');

  /// Converts ISO date `yyyy-MM-dd` to friendly text like:
  /// `Today, 17 Dec`, `Tomorrow, 18 Dec`, or `Fri, 19 Dec`.
  static String friendlyIsoDate(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Today, ${_dayMonthFmt.format(target)}';
    if (diff == 1) return 'Tomorrow, ${_dayMonthFmt.format(target)}';
    if (diff == -1) return 'Yesterday, ${_dayMonthFmt.format(target)}';
    return _shortDateFmt.format(target);
  }

  static bool isTodayIso(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return false;
    final now = DateTime.now();
    return parsed.year == now.year &&
        parsed.month == now.month &&
        parsed.day == now.day;
  }

  static String friendlyAppointmentStatus(String status) {
    return switch (status.toUpperCase()) {
      'REQUESTED' => 'Requested',
      'CONFIRMED' => 'Confirmed',
      'CHECKED_IN' => 'Checked In',
      'WAITING' => 'In Queue',
      'IN_CONSULTATION' => 'In Consultation',
      'COMPLETED' => 'Completed',
      'CANCELLED' => 'Cancelled',
      'NO_SHOW' => 'No Show',
      _ => status,
    };
  }
}
