import 'package:intl/intl.dart';

class DateFormatter {
  static const indiaOffset = Duration(minutes: 330);
  static DateTime indiaTime(DateTime instant) =>
      instant.toUtc().add(indiaOffset);
  static DateTime indiaNow() => indiaTime(DateTime.now());
  static DateTime indiaDay(DateTime instant) {
    final time = indiaTime(instant);
    return DateTime.utc(time.year, time.month, time.day);
  }

  static DateTime fromIndia(
    int year,
    int month,
    int day,
    int hour,
    int minute,
  ) => DateTime.utc(year, month, day, hour, minute).subtract(indiaOffset);
  static String calendarDate(DateTime day, {bool gu = false}) =>
      gu ? _shortDate.format(day) : _displayDate.format(day);

  static final DateFormat _displayDate = DateFormat('dd MMM yyyy');
  static final DateFormat _displayDateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _shortDate = DateFormat('dd/MM/yyyy');
  static final DateFormat _timeOnly = DateFormat('hh:mm a');

  static String formatDate(dynamic date, {bool gu = false}) {
    if (date == null) return '-';
    DateTime? dt;
    if (date is DateTime) {
      dt = date;
    } else if (date is String) {
      dt = DateTime.tryParse(date);
    }
    if (dt == null) return '-';
    return calendarDate(indiaTime(dt), gu: gu);
  }

  static String formatDateTime(dynamic date, {bool gu = false}) {
    if (date == null) return '-';
    DateTime? dt;
    if (date is DateTime) {
      dt = date;
    } else if (date is String) {
      dt = DateTime.tryParse(date);
    }
    if (dt == null) return '-';
    final time = indiaTime(dt);
    if (gu) {
      return '${_shortDate.format(time)}, ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
    return _displayDateTime.format(time);
  }

  static String formatShortDate(dynamic date) {
    if (date == null) return '-';
    DateTime? dt;
    if (date is DateTime) {
      dt = date;
    } else if (date is String) {
      dt = DateTime.tryParse(date);
    }
    if (dt == null) return '-';
    return _shortDate.format(indiaTime(dt));
  }

  static String formatTime(dynamic date) {
    if (date == null) return '-';
    DateTime? dt;
    if (date is DateTime) {
      dt = date;
    } else if (date is String) {
      dt = DateTime.tryParse(date);
    }
    if (dt == null) return '-';
    return _timeOnly.format(indiaTime(dt));
  }
}
