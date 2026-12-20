import 'package:danasense/core/money.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatRupiah', () {
    test('groups thousands with dots and no decimals', () {
      expect(formatRupiah(25000), 'Rp25.000');
      expect(formatRupiah(0), 'Rp0');
      expect(formatRupiah(1234567), 'Rp1.234.567');
    });

    test('puts the minus sign before Rp', () {
      expect(formatRupiah(-25000), '-Rp25.000');
    });
  });

  group('parseRupiah', () {
    test('reads digits and ignores everything else', () {
      expect(parseRupiah('Rp25.000'), 25000);
      expect(parseRupiah('25.000'), 25000);
    });

    test('returns null without any digit', () {
      expect(parseRupiah(''), isNull);
      expect(parseRupiah('abc'), isNull);
    });

    test('accepts 15 digits and rejects 16', () {
      expect(parseRupiah('9' * 15), 999999999999999);
      expect(parseRupiah('1' * 16), isNull);
    });
  });

  group('RupiahInputFormatter', () {
    TextEditingValue type(String text, {String old = ''}) =>
        RupiahInputFormatter().formatEditUpdate(
          TextEditingValue(text: old),
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );

    test('groups digits while typing', () {
      expect(type('25000').text, '25.000');
    });

    test('cleans pasted text', () {
      expect(type('Rp 1.250.000,-').text, '1.250.000');
    });

    test('drops leading zeros but keeps a single zero', () {
      expect(type('007').text, '7');
      expect(type('0').text, '0');
    });

    test('stays empty when cleared', () {
      expect(type('', old: '5').text, '');
    });

    test('a 16th digit keeps the old value', () {
      const old = '999.999.999.999.999';
      expect(type('${old}1', old: old).text, old);
    });

    test('puts the cursor at the end', () {
      final result = type('1250000');
      expect(
        result.selection,
        TextSelection.collapsed(offset: result.text.length),
      );
    });
  });
}
