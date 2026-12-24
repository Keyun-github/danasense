import 'package:danasense/core/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('truncateToMinute drops seconds and below', () {
    expect(
      truncateToMinute(DateTime(2026, 12, 19, 14, 30, 45, 123)),
      DateTime(2026, 12, 19, 14, 30),
    );
  });

  test('formatDateTime is Indonesian', () {
    expect(formatDateTime(DateTime(2026, 12, 19, 14, 5)), '19 Des 2026, 14.05');
  });

  test('toDbTimestamp is UTC and ends with Z', () {
    expect(
      toDbTimestamp(DateTime.utc(2026, 12, 19, 7, 30)),
      '2026-12-19T07:30:00.000Z',
    );
    final local = DateTime(2026, 12, 19, 14, 30);
    final text = toDbTimestamp(local);
    expect(text, endsWith('Z'));
    expect(DateTime.parse(text), local.toUtc());
  });

  test('months follow the calendar, across years', () {
    expect(monthRange(DateTime(2026, 12)), (
      from: DateTime(2026, 12),
      to: DateTime(2027),
    ));
    expect(addMonths(DateTime(2026), -1), DateTime(2025, 12));
    expect(addMonths(DateTime(2026, 12), 1), DateTime(2027));
  });

  test('monthOf and dayOf use the device-local date', () {
    final local = DateTime(2026, 12, 1, 0, 30);
    expect(monthOf(local.toUtc()), DateTime(2026, 12));
    expect(dayOf(local.toUtc()), DateTime(2026, 12));
    expect(dayOf(DateTime(2026, 12, 19, 23, 59)), DateTime(2026, 12, 19));
  });

  test('formatMonth is Indonesian', () {
    expect(formatMonth(DateTime(2026, 12)), 'Desember 2026');
  });

  test('long day', () {
    expect(formatLongDay(DateTime(2026, 12, 20)), 'Minggu, 20 Desember');
  });

  test('formatDay names today and yesterday', () {
    final today = DateTime(2026, 12, 20, 9);
    expect(formatDay(DateTime(2026, 12, 20), today: today), 'Hari ini');
    expect(formatDay(DateTime(2026, 12, 19), today: today), 'Kemarin');
    expect(
      formatDay(DateTime(2026, 12, 18), today: today),
      'Jumat, 18 Des 2026',
    );
    expect(formatDay(DateTime(2026, 12, 31), today: DateTime(2027)), 'Kemarin');
  });

  test('toDbDate is the calendar day, whatever the time zone', () {
    expect(toDbDate(DateTime(2026, 12)), '2026-12-01');
    expect(toDbDate(DateTime(2027, 1, 9)), '2027-01-09');
  });

  test('short month names', () {
    expect(
      [for (var m = 1; m <= 12; m++) shortMonthName(m)],
      [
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
      ],
    );
  });
}
