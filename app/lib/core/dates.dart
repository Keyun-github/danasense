import 'package:intl/intl.dart';

DateTime truncateToMinute(DateTime t) => t.isUtc
    ? DateTime.utc(t.year, t.month, t.day, t.hour, t.minute)
    : DateTime(t.year, t.month, t.day, t.hour, t.minute);

/// Device-local date and time, e.g. `19 Des 2026, 14.05`.
String formatDateTime(DateTime t) =>
    DateFormat('d MMM y, HH.mm', 'id_ID').format(t.toLocal());

/// UTC ISO-8601 ending in `Z`, as the database expects.
String toDbTimestamp(DateTime t) => t.toUtc().toIso8601String();
