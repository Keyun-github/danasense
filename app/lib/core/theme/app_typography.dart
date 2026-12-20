import 'package:material_ui/material_ui.dart';

/// The type scale of spec §6.4. Styles carry no color; the theme and the
/// widgets add it. Sizes of 20 and up use Inter Display.
abstract final class AppTypography {
  static const String text = 'Inter';
  static const String display = 'InterDisplay';

  static TextStyle get largeTitle => const TextStyle(
    fontFamily: display,
    fontSize: 34,
    height: 41 / 34,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.9,
  );

  static TextStyle get heroAmount => const TextStyle(
    fontFamily: display,
    fontSize: 52,
    height: 60 / 52,
    fontWeight: FontWeight.w300,
    letterSpacing: -2,
  );

  /// The "Rp" next to [heroAmount] (plan).
  static TextStyle get heroCurrency => const TextStyle(
    fontFamily: display,
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w300,
  );

  static TextStyle get cardAmount => const TextStyle(
    fontFamily: display,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.7,
  );

  static TextStyle get section => const TextStyle(
    fontFamily: display,
    fontSize: 20,
    height: 24 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
  );

  static TextStyle get group => const TextStyle(
    fontFamily: text,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  static TextStyle get body => const TextStyle(
    fontFamily: text,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.2,
  );

  static TextStyle get rowTitle => const TextStyle(
    fontFamily: text,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
  );

  static TextStyle get caption => const TextStyle(
    fontFamily: text,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  static TextStyle get tabLabel => const TextStyle(
    fontFamily: text,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  );

  static TextStyle get smallDate => const TextStyle(
    fontFamily: text,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// Button labels (plan).
  static TextStyle get button => const TextStyle(
    fontFamily: text,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  /// All money is shown in tabular figures so columns line up.
  static TextStyle money(TextStyle style) => style.copyWith(
    fontFeatures: [...?style.fontFeatures, const FontFeature.tabularFigures()],
  );
}
