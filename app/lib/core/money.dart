import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Longest amount the app accepts. Fits an `int` and a Postgres `bigint`.
const int kMaxMoneyDigits = 15;

final _nonDigits = RegExp('[^0-9]');
final _leadingZeros = RegExp(r'^0+(?=\d)');
final _grouped = NumberFormat.decimalPattern('id_ID');

/// `25000` -> `Rp25.000`, `-25000` -> `-Rp25.000`.
String formatRupiah(int amount) =>
    '${amount < 0 ? '-' : ''}Rp${_grouped.format(amount.abs())}';

/// Reads the digits of [text]. Null when there is none, or more than
/// [kMaxMoneyDigits].
int? parseRupiah(String text) {
  final digits = text.replaceAll(_nonDigits, '');
  if (digits.isEmpty || digits.length > kMaxMoneyDigits) return null;
  return int.parse(digits);
}

/// Shows `25.000` while the user types. The `Rp` prefix belongs to the field.
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text
        .replaceAll(_nonDigits, '')
        .replaceFirst(_leadingZeros, '');
    if (digits.length > kMaxMoneyDigits) return oldValue;
    final text = digits.isEmpty ? '' : _grouped.format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
