/// Quantities are whole thousandths, so 0,375 kg is 375.
const int kOneUnit = 1000;

/// The largest quantity that can be typed: 999999,999.
const int kMaxQuantity = 999999999;

final _quantity = RegExp(r'^(\d{1,6})(?:[.,](\d{1,3}))?$');
final _trailingZeros = RegExp(r'0+$');

/// `0,375` -> 375, `2` -> 2000. A comma and a dot both start the decimals.
/// Null when [text] is not a quantity above 0 with at most 3 decimals.
int? parseQuantity(String text) {
  final match = _quantity.firstMatch(text.trim());
  if (match == null) return null;
  final thousandths =
      int.parse(match[1]!) * kOneUnit +
      int.parse((match[2] ?? '').padRight(3, '0'));
  return thousandths == 0 ? null : thousandths;
}

/// 375 -> `0,375`, 2000 -> `2`.
String formatQuantity(int thousandths) {
  final decimals = (thousandths % kOneUnit)
      .toString()
      .padLeft(3, '0')
      .replaceFirst(_trailingZeros, '');
  final whole = '${thousandths ~/ kOneUnit}';
  return decimals.isEmpty ? whole : '$whole,$decimals';
}
