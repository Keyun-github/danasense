import 'package:material_ui/material_ui.dart';

/// The v3 type scale (spec §6.4), all Plus Jakarta Sans. Styles carry no
/// color; the theme and the widgets add it.
abstract final class AppTypography {
  static const String family = 'PlusJakartaSans';

  static TextStyle get largeTitle => const TextStyle(
    fontFamily: family,
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.9,
  );

  static TextStyle get heroAmount => const TextStyle(
    fontFamily: family,
    fontSize: 44,
    height: 50 / 44,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.6,
  );

  static TextStyle get heroCurrency => const TextStyle(
    fontFamily: family,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );

  static TextStyle get cardAmount => const TextStyle(
    fontFamily: family,
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
  );

  static TextStyle get section => const TextStyle(
    fontFamily: family,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
  );

  static TextStyle get group => const TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.2,
  );

  static TextStyle get sheetTitle => const TextStyle(
    fontFamily: family,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
  );

  static TextStyle get rowTitle => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  static TextStyle get menuItem => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  static TextStyle get rowAmount => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  static TextStyle get formLabel => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  static TextStyle get formValue => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
  );

  static TextStyle get button => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  static TextStyle get smallButton => const TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  );

  static TextStyle get chip => const TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  static TextStyle get segment => const TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  );

  static TextStyle get smallLabel => const TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  static TextStyle get heroLabel => const TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  static TextStyle get caption => const TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 17 / 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static TextStyle get monthYear => const TextStyle(
    fontFamily: family,
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  static TextStyle get monthName => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.2,
  );

  static TextStyle get body => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
  );

  /// All money is shown in tabular figures so columns line up.
  static TextStyle money(TextStyle style) => style.copyWith(
    fontFeatures: [...?style.fontFeatures, const FontFeature.tabularFigures()],
  );
}
