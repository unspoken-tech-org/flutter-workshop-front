import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:intl/intl.dart';

extension DateTimeFormat on DateTime {
  String formatDate() {
    return BrFormat.date(this);
  }

  String formatDateTime() {
    return DateFormat('dd/MM/yyyy HH:mm').format(this);
  }

  String formatTime() {
    return DateFormat('HH:mm').format(this);
  }
}

/// Compara e combina só o dia do calendário, sem perder a hora original.
extension DateTimeCalendarDay on DateTime {
  bool isSameCalendarDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  /// Dia de [calendarDay] com a hora, minuto, segundo e frações deste
  /// instante, mantendo UTC ou local.
  DateTime onCalendarDayOf(DateTime calendarDay) {
    final y = calendarDay.year;
    final m = calendarDay.month;
    final d = calendarDay.day;
    return isUtc
        ? DateTime.utc(y, m, d, hour, minute, second, millisecond, microsecond)
        : DateTime(y, m, d, hour, minute, second, millisecond, microsecond);
  }
}
