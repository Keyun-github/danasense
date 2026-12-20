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
}
