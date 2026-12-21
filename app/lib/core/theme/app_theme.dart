import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Status and navigation bars are transparent (edge to edge); only the icon
/// brightness follows the theme.
SystemUiOverlayStyle overlayStyleFor(Brightness brightness) {
  final iconBrightness = brightness == Brightness.light
      ? Brightness.dark
      : Brightness.light;
  return SystemUiOverlayStyle(
    statusBarColor: const Color(0x00000000),
    statusBarIconBrightness: iconBrightness,
    statusBarBrightness: brightness,
    systemNavigationBarColor: const Color(0x00000000),
    systemNavigationBarIconBrightness: iconBrightness,
    systemNavigationBarDividerColor: const Color(0x00000000),
    systemNavigationBarContrastEnforced: false,
  );
}

/// One theme per brightness, built from the spec's tokens (§6).
ThemeData buildAppTheme(Brightness brightness) {
  final isLight = brightness == Brightness.light;
  final c = isLight ? AppColors.light : AppColors.dark;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.selected,
    onPrimary: c.onSelected,
    primaryContainer: c.well,
    onPrimaryContainer: c.ink,
    secondary: c.ink2,
    onSecondary: c.onSelected,
    secondaryContainer: c.well,
    onSecondaryContainer: c.ink,
    tertiary: c.income,
    error: c.danger,
    onError: isLight ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
    surface: c.canvas,
    onSurface: c.ink,
    onSurfaceVariant: c.ink2,
    outline: c.ink3,
    outlineVariant: c.separator,
    inverseSurface: c.ink,
    onInverseSurface: c.canvas,
    surfaceTint: const Color(0x00000000),
    surfaceContainerLowest: c.card,
    surfaceContainerLow: c.card,
    surfaceContainer: c.card,
    surfaceContainerHigh: c.card,
    surfaceContainerHighest: c.card,
  );

  final base = ThemeData(brightness: brightness, useMaterial3: true).textTheme
      .apply(
        fontFamily: AppTypography.text,
        bodyColor: c.ink,
        displayColor: c.ink,
      );
  final textTheme = base.copyWith(
    displayLarge: AppTypography.heroAmount.copyWith(color: c.ink),
    displayMedium: base.displayMedium?.copyWith(
      fontFamily: AppTypography.display,
    ),
    displaySmall: base.displaySmall?.copyWith(
      fontFamily: AppTypography.display,
    ),
    headlineLarge: AppTypography.largeTitle.copyWith(color: c.ink),
    headlineMedium: base.headlineMedium?.copyWith(
      fontFamily: AppTypography.display,
    ),
    headlineSmall: AppTypography.cardAmount.copyWith(color: c.ink),
    titleLarge: AppTypography.section.copyWith(color: c.ink),
    titleMedium: AppTypography.rowTitle.copyWith(color: c.ink),
    titleSmall: AppTypography.group.copyWith(color: c.ink),
    bodyLarge: AppTypography.body.copyWith(color: c.ink),
    bodyMedium: const TextStyle(
      fontFamily: AppTypography.text,
      fontSize: 15,
      height: 20 / 15,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.1,
    ).copyWith(color: c.ink),
    bodySmall: AppTypography.caption.copyWith(color: c.ink2),
    labelLarge: AppTypography.button.copyWith(color: c.ink),
    labelMedium: AppTypography.smallDate.copyWith(color: c.ink),
    labelSmall: AppTypography.tabLabel.copyWith(color: c.ink),
  );

  const stadium = StadiumBorder();
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide.none,
  );
  final errorBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: c.danger),
  );
  final noSplashButton = ButtonStyle(
    textStyle: WidgetStatePropertyAll(AppTypography.button),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppTypography.text,
    colorScheme: scheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: c.canvas,
    canvasColor: c.card,
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.well,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.canvas,
      surfaceTintColor: const Color(0x00000000),
      scrolledUnderElevation: 0,
      foregroundColor: c.ink,
      centerTitle: true,
      titleTextStyle: AppTypography.button.copyWith(color: c.ink),
      systemOverlayStyle: overlayStyleFor(brightness),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: noSplashButton.merge(
        FilledButton.styleFrom(
          shape: stadium,
          minimumSize: const Size(0, 44),
          backgroundColor: c.selected,
          foregroundColor: c.onSelected,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: noSplashButton.merge(
        OutlinedButton.styleFrom(
          shape: stadium,
          minimumSize: const Size(0, 50),
          foregroundColor: c.ink,
          side: BorderSide(color: c.separator),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: noSplashButton.merge(TextButton.styleFrom(foregroundColor: c.ink)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: c.ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.sheetCell,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      disabledBorder: fieldBorder,
      focusedBorder: fieldBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.selected,
      foregroundColor: c.onSelected,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      selectedIcon: const SizedBox.shrink(),
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(stadium),
        side: const WidgetStatePropertyAll(BorderSide.none),
        minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.selected
              : c.segmentTrack,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.onSelected : c.ink,
        ),
      ),
    ),
    // A theme cannot blur: the popup menus and dialogs are plain cards until
    // Task 4 (glass confirm dialog) and Part 2 (menus).
    popupMenuTheme: PopupMenuThemeData(
      color: c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    cardTheme: CardThemeData(
      color: c.card,
      elevation: 0,
      shadowColor: const Color(0x00000000),
      surfaceTintColor: const Color(0x00000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: c.cardBorder),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.selected,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: c.onSelected),
      shape: stadium,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: c.ink2,
      collapsedIconColor: c.ink2,
    ),
    listTileTheme: ListTileThemeData(iconColor: c.ink2),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.ink2,
      circularTrackColor: const Color(0x00000000),
      strokeWidth: 2.5,
    ),
    dividerTheme: DividerThemeData(color: c.separator, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      height: 62,
      backgroundColor: const Color(0x00000000),
      elevation: 0,
      surfaceTintColor: const Color(0x00000000),
      shadowColor: const Color(0x00000000),
      indicatorColor: c.well,
      indicatorShape: stadium,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppTypography.tabLabel.copyWith(
                fontWeight: FontWeight.w600,
                color: c.ink,
              )
            : AppTypography.tabLabel.copyWith(color: c.ink2),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected) ? c.ink : c.ink2,
        ),
      ),
    ),
  );
}
