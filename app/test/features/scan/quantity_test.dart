import 'package:danasense/features/scan/domain/quantity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a comma or a dot as the decimal sign', () {
    expect(parseQuantity('0,375'), 375);
    expect(parseQuantity('0.375'), 375);
    expect(parseQuantity(' 2 '), 2000);
    expect(parseQuantity('1,50'), 1500);
    expect(parseQuantity('999999'), 999999000);
  });

  test('refuses what is not a quantity', () {
    const refused = ['', '0', '0,000', '1,2345', 'abc', '-1', '1,', '1.000,5'];
    for (final text in refused) {
      expect(parseQuantity(text), isNull, reason: text);
    }
    expect(parseQuantity('1000000'), isNull);
  });

  test('shows no needless zeros', () {
    expect(formatQuantity(375), '0,375');
    expect(formatQuantity(1500), '1,5');
    expect(formatQuantity(2000), '2');
    expect(formatQuantity(5), '0,005');
  });
}
