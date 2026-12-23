import 'package:material_ui/material_ui.dart';

/// Every color token of the v3 design (spec §6.1), light and dark.
/// Read it with [AppColors.of]; the theme carries it as an extension.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.card,
    required this.cardBorder,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.separator,
    required this.well,
    required this.roundButton,
    required this.chipBorder,
    required this.selected,
    required this.onSelected,
    required this.onSelectedSecondary,
    required this.segmentTrack,
    required this.hero,
    required this.onHero,
    required this.onHeroSecondary,
    required this.heroButton,
    required this.heroAction,
    required this.onHeroAction,
    required this.income,
    required this.expense,
    required this.danger,
    required this.warning,
    required this.warningFill,
    required this.tabBar,
    required this.tabBarBorder,
    required this.tabIcon,
    required this.tabPill,
    required this.onTabPill,
    required this.menu,
    required this.menuBorder,
    required this.menuSeparator,
    required this.sheet,
    required this.sheetCell,
    required this.compactBar,
    required this.menuScrim,
    required this.sheetBackdrop,
    required this.tabBarSolid,
    required this.firmBorder,
    required this.tabBarShadow,
    required this.menuShadow,
    required this.sheetShadow,
  });

  final Color canvas;
  final Color card;
  final Color cardBorder;
  final Color ink;
  final Color ink2;

  /// Decoration only (chevrons, icon placeholders), never text.
  final Color ink3;
  final Color separator;
  final Color well;
  final Color roundButton;
  final Color chipBorder;
  final Color selected;
  final Color onSelected;
  final Color onSelectedSecondary;
  final Color segmentTrack;
  final Color hero;
  final Color onHero;
  final Color onHeroSecondary;
  final Color heroButton;
  final Color heroAction;
  final Color onHeroAction;
  final Color income;
  final Color expense;
  final Color danger;

  /// Text and icon of something to check, on [warningFill] or on a sheet.
  final Color warning;
  final Color warningFill;
  final Color tabBar;
  final Color tabBarBorder;
  final Color tabIcon;
  final Color tabPill;
  final Color onTabPill;
  final Color menu;
  final Color menuBorder;
  final Color menuSeparator;
  final Color sheet;
  final Color sheetCell;
  final Color compactBar;
  final Color menuScrim;
  final Color sheetBackdrop;

  /// Opaque stand-in for the dark tab bar under high contrast.
  final Color tabBarSolid;

  /// Border and separator under high contrast.
  final Color firmBorder;
  final Color tabBarShadow;
  final Color menuShadow;
  final Color sheetShadow;

  static const AppColors light = AppColors(
    canvas: Color(0xFFF2F2F4),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE8E8EC),
    ink: Color(0xFF1C1C1E),
    ink2: Color(0xFF66666B),
    ink3: Color(0xFFAEAEB2),
    separator: Color(0xFFEDEDF0),
    well: Color(0xFFF2F2F4),
    roundButton: Color(0xFFE5E5EA),
    chipBorder: Color(0xFFE2E2E7),
    selected: Color(0xFF1C1C1E),
    onSelected: Color(0xFFFFFFFF),
    onSelectedSecondary: Color.fromRGBO(255, 255, 255, 0.66),
    segmentTrack: Color(0xFFE5E5EA),
    hero: Color(0xFF000000),
    onHero: Color(0xFFFFFFFF),
    onHeroSecondary: Color.fromRGBO(255, 255, 255, 0.64),
    heroButton: Color.fromRGBO(255, 255, 255, 0.14),
    heroAction: Color(0xFF5AD67D),
    onHeroAction: Color(0xFF062A12),
    income: Color(0xFF17803D),
    expense: Color(0xFFC4001A),
    danger: Color(0xFFC4001A),
    warning: Color(0xFF805300),
    warningFill: Color(0xFFFFF3D1),
    tabBar: Color.fromRGBO(22, 22, 24, 0.80),
    tabBarBorder: Color.fromRGBO(255, 255, 255, 0.12),
    tabIcon: Color.fromRGBO(255, 255, 255, 0.80),
    tabPill: Color(0xFFFFFFFF),
    onTabPill: Color(0xFF1C1C1E),
    menu: Color.fromRGBO(250, 250, 252, 0.80),
    menuBorder: Color.fromRGBO(255, 255, 255, 0.85),
    menuSeparator: Color.fromRGBO(60, 60, 67, 0.14),
    sheet: Color.fromRGBO(244, 244, 246, 0.94),
    sheetCell: Color(0xFFFFFFFF),
    compactBar: Color.fromRGBO(242, 242, 244, 0.80),
    menuScrim: Color.fromRGBO(0, 0, 0, 0.14),
    sheetBackdrop: Color.fromRGBO(0, 0, 0, 0.30),
    tabBarSolid: Color(0xFF161618),
    firmBorder: Color.fromRGBO(60, 60, 67, 0.45),
    tabBarShadow: Color.fromRGBO(0, 0, 0, 0.24),
    menuShadow: Color.fromRGBO(0, 0, 0, 0.20),
    sheetShadow: Color.fromRGBO(0, 0, 0, 0.18),
  );

  static const AppColors dark = AppColors(
    canvas: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    cardBorder: Color.fromRGBO(255, 255, 255, 0.06),
    ink: Color(0xFFF5F5F7),
    ink2: Color(0xFFA1A1A6),
    ink3: Color(0xFF636366),
    separator: Color.fromRGBO(255, 255, 255, 0.08),
    well: Color(0xFF2C2C2E),
    roundButton: Color(0xFF2C2C2E),
    chipBorder: Color.fromRGBO(255, 255, 255, 0.08),
    selected: Color(0xFFF5F5F7),
    onSelected: Color(0xFF000000),
    onSelectedSecondary: Color.fromRGBO(0, 0, 0, 0.60),
    segmentTrack: Color(0xFF2C2C2E),
    hero: Color(0xFF2C2C2E),
    onHero: Color(0xFFFFFFFF),
    onHeroSecondary: Color.fromRGBO(255, 255, 255, 0.64),
    heroButton: Color.fromRGBO(255, 255, 255, 0.12),
    heroAction: Color(0xFF5AD67D),
    onHeroAction: Color(0xFF062A12),
    income: Color(0xFF5AD67D),
    expense: Color(0xFFFF6961),
    danger: Color(0xFFFF6961),
    warning: Color(0xFFFFD466),
    warningFill: Color(0xFF453A16),
    tabBar: Color.fromRGBO(44, 44, 46, 0.80),
    tabBarBorder: Color.fromRGBO(255, 255, 255, 0.12),
    tabIcon: Color.fromRGBO(255, 255, 255, 0.76),
    tabPill: Color(0xFFF5F5F7),
    onTabPill: Color(0xFF000000),
    menu: Color.fromRGBO(40, 40, 42, 0.82),
    menuBorder: Color.fromRGBO(255, 255, 255, 0.12),
    menuSeparator: Color.fromRGBO(255, 255, 255, 0.10),
    sheet: Color.fromRGBO(28, 28, 30, 0.94),
    sheetCell: Color(0xFF2C2C2E),
    compactBar: Color.fromRGBO(0, 0, 0, 0.72),
    menuScrim: Color.fromRGBO(0, 0, 0, 0.40),
    sheetBackdrop: Color.fromRGBO(0, 0, 0, 0.60),
    tabBarSolid: Color(0xFF2C2C2E),
    firmBorder: Color.fromRGBO(235, 235, 245, 0.35),
    tabBarShadow: Color.fromRGBO(0, 0, 0, 0.60),
    menuShadow: Color.fromRGBO(0, 0, 0, 0.60),
    sheetShadow: Color.fromRGBO(0, 0, 0, 0.18),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  List<Color> get _all => [
    canvas,
    card,
    cardBorder,
    ink,
    ink2,
    ink3,
    separator,
    well,
    roundButton,
    chipBorder,
    selected,
    onSelected,
    onSelectedSecondary,
    segmentTrack,
    hero,
    onHero,
    onHeroSecondary,
    heroButton,
    heroAction,
    onHeroAction,
    income,
    expense,
    danger,
    warning,
    warningFill,
    tabBar,
    tabBarBorder,
    tabIcon,
    tabPill,
    onTabPill,
    menu,
    menuBorder,
    menuSeparator,
    sheet,
    sheetCell,
    compactBar,
    menuScrim,
    sheetBackdrop,
    tabBarSolid,
    firmBorder,
    tabBarShadow,
    menuShadow,
    sheetShadow,
  ];

  @override
  AppColors copyWith({
    Color? canvas,
    Color? card,
    Color? cardBorder,
    Color? ink,
    Color? ink2,
    Color? ink3,
    Color? separator,
    Color? well,
    Color? roundButton,
    Color? chipBorder,
    Color? selected,
    Color? onSelected,
    Color? onSelectedSecondary,
    Color? segmentTrack,
    Color? hero,
    Color? onHero,
    Color? onHeroSecondary,
    Color? heroButton,
    Color? heroAction,
    Color? onHeroAction,
    Color? income,
    Color? expense,
    Color? danger,
    Color? warning,
    Color? warningFill,
    Color? tabBar,
    Color? tabBarBorder,
    Color? tabIcon,
    Color? tabPill,
    Color? onTabPill,
    Color? menu,
    Color? menuBorder,
    Color? menuSeparator,
    Color? sheet,
    Color? sheetCell,
    Color? compactBar,
    Color? menuScrim,
    Color? sheetBackdrop,
    Color? tabBarSolid,
    Color? firmBorder,
    Color? tabBarShadow,
    Color? menuShadow,
    Color? sheetShadow,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      card: card ?? this.card,
      cardBorder: cardBorder ?? this.cardBorder,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      separator: separator ?? this.separator,
      well: well ?? this.well,
      roundButton: roundButton ?? this.roundButton,
      chipBorder: chipBorder ?? this.chipBorder,
      selected: selected ?? this.selected,
      onSelected: onSelected ?? this.onSelected,
      onSelectedSecondary: onSelectedSecondary ?? this.onSelectedSecondary,
      segmentTrack: segmentTrack ?? this.segmentTrack,
      hero: hero ?? this.hero,
      onHero: onHero ?? this.onHero,
      onHeroSecondary: onHeroSecondary ?? this.onHeroSecondary,
      heroButton: heroButton ?? this.heroButton,
      heroAction: heroAction ?? this.heroAction,
      onHeroAction: onHeroAction ?? this.onHeroAction,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      danger: danger ?? this.danger,
      warning: warning ?? this.warning,
      warningFill: warningFill ?? this.warningFill,
      tabBar: tabBar ?? this.tabBar,
      tabBarBorder: tabBarBorder ?? this.tabBarBorder,
      tabIcon: tabIcon ?? this.tabIcon,
      tabPill: tabPill ?? this.tabPill,
      onTabPill: onTabPill ?? this.onTabPill,
      menu: menu ?? this.menu,
      menuBorder: menuBorder ?? this.menuBorder,
      menuSeparator: menuSeparator ?? this.menuSeparator,
      sheet: sheet ?? this.sheet,
      sheetCell: sheetCell ?? this.sheetCell,
      compactBar: compactBar ?? this.compactBar,
      menuScrim: menuScrim ?? this.menuScrim,
      sheetBackdrop: sheetBackdrop ?? this.sheetBackdrop,
      tabBarSolid: tabBarSolid ?? this.tabBarSolid,
      firmBorder: firmBorder ?? this.firmBorder,
      tabBarShadow: tabBarShadow ?? this.tabBarShadow,
      menuShadow: menuShadow ?? this.menuShadow,
      sheetShadow: sheetShadow ?? this.sheetShadow,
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
