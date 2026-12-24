import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Longest amount the app accepts. Fits an `int` and a Postgres `bigint`.
const int kMaxMoneyDigits = 15;

final _digit = RegExp('[0-9]');
final _nonDigits = RegExp('[^0-9]');
final _leadingZeros = RegExp(r'^0+(?=\d)');
final _decimals = RegExp(r'([.,])\d{1,2}\D*$');
final _grouped = NumberFormat.decimalPattern('id_ID');

/// `25000` -> `Rp25.000`, `-25000` -> `-Rp25.000`.
String formatRupiah(int amount) =>
    '${amount < 0 ? '-' : ''}Rp${_grouped.format(amount.abs())}';

/// `1302` -> `1.302`, for a number that is not money.
String formatCount(int count) => _grouped.format(count);

/// Drops the `,00` of a pasted `25.000,00`, and the `.00` of `25,000.00` as
/// m-BCA writes it. A lone dot always groups thousands: that is what the field
/// itself shows, also halfway through a backspace (`25.00`).
String _withoutDecimals(String text) {
  final match = _decimals.firstMatch(text);
  if (match == null) return text;
  final isDecimal = match[1] == ',' || text.contains(',');
  return isDecimal ? text.substring(0, match.start) : text;
}

/// Reads the digits of [text], without decimals. Null when there is none, or
/// more than [kMaxMoneyDigits].
int? parseRupiah(String text) {
  final digits = _withoutDecimals(text).replaceAll(_nonDigits, '');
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
    final whole = _withoutDecimals(newValue.text);
    final digits = whole
        .replaceAll(_nonDigits, '')
        .replaceFirst(_leadingZeros, '');
    if (digits.length > kMaxMoneyDigits) return oldValue;
    final text = digits.isEmpty ? '' : _grouped.format(int.parse(digits));

    final cursor = newValue.selection.end;
    final digitsAfterCursor = cursor < 0 || cursor >= whole.length
        ? 0
        : whole.substring(cursor).replaceAll(_nonDigits, '').length;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: _offsetBefore(text, digitsAfterCursor),
      ),
    );
  }

  /// The leftmost offset in [text] with [digitsAfter] digits to its right, so
  /// that a backspace there always removes a digit and never only a dot.
  int _offsetBefore(String text, int digitsAfter) {
    var offset = text.length;
    for (var left = digitsAfter; left > 0 && offset > 0; offset--) {
      if (_digit.hasMatch(text[offset - 1])) left--;
    }
    while (offset > 0 && !_digit.hasMatch(text[offset - 1])) {
      offset--;
    }
    return offset;
  }
}
