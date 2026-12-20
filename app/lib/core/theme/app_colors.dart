import 'package:material_ui/material_ui.dart';

/// Every color token of the glass design (spec §6.1-§6.3), light and dark.
/// Read it with [AppColors.of]; the theme carries it as an extension.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.separator,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.tabPill,
    required this.segmentTrack,
    required this.segmentSelected,
    required this.sheetCell,
    required this.income,
    required this.danger,
    required this.scrim,
    required this.gradientA,
    required this.gradientB,
    required this.glassFill,
    required this.glassBorder,
    required this.strongFill,
    required this.strongBorder,
    required this.frostFill,
    required this.frostBorder,
    required this.solidSurface,
    required this.solidBorder,
    required this.shadow,
  });

  final Color canvas;
  final Color ink;
  final Color ink2;

  /// Decoration only (chevrons, icon placeholders), never text.
  final Color ink3;
  final Color separator;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color tabPill;
  final Color segmentTrack;

  /// Opaque fill of the selected segment, so it reads on the track.
  final Color segmentSelected;
  final Color sheetCell;
  final Color income;
  final Color danger;
  final Color scrim;
  final Color gradientA;
  final Color gradientB;
  final Color glassFill;
  final Color glassBorder;
  final Color strongFill;
  final Color strongBorder;
  final Color frostFill;
  final Color frostBorder;

  /// Opaque stand-in for glass under high contrast, and for menus.
  final Color solidSurface;
  final Color solidBorder;
  final Color shadow;

  static const AppColors light = AppColors(
    canvas: Color(0xFFF2F2F7),
    ink: Color(0xFF1D1D1F),
    ink2: Color(0xFF5E5E63),
    ink3: Color(0xFFAEAEB2),
    separator: Color.fromRGBO(60, 60, 67, 0.18),
    accent: Color(0xFF1D1D1F),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color.fromRGBO(118, 118, 128, 0.14),
    tabPill: Color.fromRGBO(0, 0, 0, 0.07),
    segmentTrack: Color.fromRGBO(118, 118, 128, 0.14),
    segmentSelected: Color(0xFFFFFFFF),
    sheetCell: Color.fromRGBO(255, 255, 255, 0.72),
    income: Color(0xFF1F7A35),
    danger: Color(0xFFC4001A),
    scrim: Color.fromRGBO(0, 0, 0, 0.10),
    gradientA: Color.fromRGBO(140, 180, 255, 0.55),
    gradientB: Color.fromRGBO(168, 170, 255, 0.45),
    glassFill: Color.fromRGBO(255, 255, 255, 0.52),
    glassBorder: Color.fromRGBO(255, 255, 255, 0.75),
    strongFill: Color.fromRGBO(250, 250, 253, 0.76),
    strongBorder: Color.fromRGBO(255, 255, 255, 0.60),
    frostFill: Color.fromRGBO(255, 255, 255, 0.80),
    frostBorder: Color.fromRGBO(255, 255, 255, 0.60),
    solidSurface: Color(0xFFFFFFFF),
    solidBorder: Color.fromRGBO(60, 60, 67, 0.45),
    shadow: Color.fromRGBO(0, 0, 0, 0.12),
  );

  static const AppColors dark = AppColors(
    canvas: Color(0xFF000000),
    ink: Color(0xFFF5F5F7),
    ink2: Color(0xFFA1A1A6),
    ink3: Color(0xFF636366),
    separator: Color.fromRGBO(84, 84, 88, 0.55),
    accent: Color(0xFFF5F5F7),
    onAccent: Color(0xFF000000),
    accentSoft: Color.fromRGBO(255, 255, 255, 0.12),
    tabPill: Color.fromRGBO(255, 255, 255, 0.13),
    segmentTrack: Color.fromRGBO(118, 118, 128, 0.26),
    segmentSelected: Color(0xFF636366),
    sheetCell: Color.fromRGBO(255, 255, 255, 0.07),
    income: Color(0xFF30D158),
    danger: Color(0xFFFF6961),
    scrim: Color.fromRGBO(0, 0, 0, 0.35),
    gradientA: Color.fromRGBO(55, 95, 215, 0.55),
    gradientB: Color.fromRGBO(85, 85, 210, 0.42),
    glassFill: Color.fromRGBO(44, 44, 48, 0.48),
    glassBorder: Color.fromRGBO(255, 255, 255, 0.14),
    strongFill: Color.fromRGBO(30, 30, 33, 0.74),
    strongBorder: Color.fromRGBO(255, 255, 255, 0.10),
    frostFill: Color.fromRGBO(28, 28, 30, 0.78),
    frostBorder: Color.fromRGBO(255, 255, 255, 0.10),
    solidSurface: Color(0xFF1C1C1E),
    solidBorder: Color.fromRGBO(235, 235, 245, 0.35),
    shadow: Color.fromRGBO(0, 0, 0, 0.50),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  List<Color> get _all => [
    canvas, ink, ink2, ink3, separator, accent, onAccent, accentSoft, tabPill,
    segmentTrack,
    segmentSelected,
    sheetCell,
    income,
    danger,
    scrim,
    gradientA,
    gradientB,
    glassFill, glassBorder, strongFill, strongBorder, frostFill, frostBorder,
    solidSurface, solidBorder, shadow, //
  ];

  @override
  AppColors copyWith({
    Color? canvas,
    Color? ink,
    Color? ink2,
    Color? ink3,
    Color? separator,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? tabPill,
    Color? segmentTrack,
    Color? segmentSelected,
    Color? sheetCell,
    Color? income,
    Color? danger,
    Color? scrim,
    Color? gradientA,
    Color? gradientB,
    Color? glassFill,
    Color? glassBorder,
    Color? strongFill,
    Color? strongBorder,
    Color? frostFill,
    Color? frostBorder,
    Color? solidSurface,
    Color? solidBorder,
    Color? shadow,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      separator: separator ?? this.separator,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      tabPill: tabPill ?? this.tabPill,
      segmentTrack: segmentTrack ?? this.segmentTrack,
      segmentSelected: segmentSelected ?? this.segmentSelected,
      sheetCell: sheetCell ?? this.sheetCell,
      income: income ?? this.income,
      danger: danger ?? this.danger,
      scrim: scrim ?? this.scrim,
      gradientA: gradientA ?? this.gradientA,
      gradientB: gradientB ?? this.gradientB,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      strongFill: strongFill ?? this.strongFill,
      strongBorder: strongBorder ?? this.strongBorder,
      frostFill: frostFill ?? this.frostFill,
      frostBorder: frostBorder ?? this.frostBorder,
      solidSurface: solidSurface ?? this.solidSurface,
      solidBorder: solidBorder ?? this.solidBorder,
      shadow: shadow ?? this.shadow,
    );
  }

  /// Light and dark never blend: the theme switches whole.
  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return t < 0.5 ? this : other;
  }

  @override
  bool operator ==(Object other) => other is AppColors && _sameColors(other);

  bool _sameColors(AppColors other) {
    final a = _all, b = other._all;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_all);
}
