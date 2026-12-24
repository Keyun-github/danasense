import 'package:intl/intl.dart';

DateTime truncateToMinute(DateTime t) => t.isUtc
    ? DateTime.utc(t.year, t.month, t.day, t.hour, t.minute)
    : DateTime(t.year, t.month, t.day, t.hour, t.minute);

/// The device-local day of [t], at midnight.
DateTime dayOf(DateTime t) {
  final local = t.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// The first day of the device-local month of [t], at midnight.
DateTime monthOf(DateTime t) {
  final local = t.toLocal();
  return DateTime(local.year, local.month);
}

DateTime addMonths(DateTime month, int delta) =>
    DateTime(month.year, month.month + delta);

/// From the start of [month] up to, but not including, the next one.
({DateTime from, DateTime to}) monthRange(DateTime month) =>
    (from: month, to: addMonths(month, 1));

/// Device-local date and time, e.g. `19 Des 2026, 14.05`.
String formatDateTime(DateTime t) =>
    DateFormat('d MMM y, HH.mm', 'id_ID').format(t.toLocal());

/// E.g. `Desember 2026`.
String formatMonth(DateTime month) =>
    DateFormat('MMMM y', 'id_ID').format(month);

/// E.g. `Sabtu, 19 Desember`.
String formatLongDay(DateTime t) =>
    DateFormat('EEEE, d MMMM', 'id_ID').format(t.toLocal());

const _shortMonthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// E.g. `Mei` for 5 (1 = January).
String shortMonthName(int month) => _shortMonthNames[month - 1];

/// `Hari ini`, `Kemarin`, or e.g. `Sabtu, 19 Des 2026`.
String formatDay(DateTime day, {required DateTime today}) {
  final now = dayOf(today);
  final date = dayOf(day);
  if (date == now) return 'Hari ini';
  if (date == DateTime(now.year, now.month, now.day - 1)) return 'Kemarin';
  return DateFormat('EEEE, d MMM y', 'id_ID').format(date);
}

/// `2026-12-23T12:40` in WIB, the clock printed on receipts and proofs, whatever
/// the phone's time zone.
String jakartaMinute(DateTime t) =>
    t.toUtc().add(const Duration(hours: 7)).toIso8601String().substring(0, 16);

/// `2026-12-01`, a Postgres `date`. No time zone is applied.
String toDbDate(DateTime day) => DateFormat('yyyy-MM-dd').format(day);

/// UTC ISO-8601 ending in `Z`, as the database expects.
String toDbTimestamp(DateTime t) => t.toUtc().toIso8601String();
