import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/core/theme/app_typography.dart';
import 'package:danasense/core/theme/font_licenses.dart';
import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  void checkTokens(Brightness b, AppColors c) {
    final theme = buildAppTheme(b);
    expect(theme.extension<AppColors>(), c);
    expect(theme.scaffoldBackgroundColor, c.canvas);
    expect(theme.colorScheme.primary, c.selected);
    expect(theme.colorScheme.onPrimary, c.onSelected);
    expect(theme.colorScheme.error, c.danger);
    expect(theme.inputDecorationTheme.fillColor, c.sheetCell);
    expect(theme.snackBarTheme.backgroundColor, c.selected);
    expect(theme.snackBarTheme.shape, isA<StadiumBorder>());
    final seg = theme.segmentedButtonTheme.style!.backgroundColor!;
    expect(seg.resolve({WidgetState.selected}), c.selected);
    expect(seg.resolve({}), c.segmentTrack);
    expect(theme.floatingActionButtonTheme.backgroundColor, c.selected);
    // The border alone cannot be seen on a sheet.
    final outlined = theme.outlinedButtonTheme.style!.backgroundColor!;
    expect(outlined.resolve({}), c.sheetCell);
  }

  test('light tokens', () {
    checkTokens(Brightness.light, AppColors.light);
    expect(AppColors.light.canvas, const Color(0xFFF2F2F4));
    expect(AppColors.light.hero, const Color(0xFF000000));
    expect(AppColors.light.heroAction, const Color(0xFF5AD67D));
    expect(AppColors.light.income, const Color(0xFF17803D));
    expect(AppColors.light.expense, const Color(0xFFC4001A));
  });

  test('dark tokens', () {
    checkTokens(Brightness.dark, AppColors.dark);
    expect(AppColors.dark.canvas, const Color(0xFF000000));
    expect(AppColors.dark.hero, const Color(0xFF2C2C2E));
    expect(AppColors.dark.income, const Color(0xFF5AD67D));
    expect(AppColors.dark.expense, const Color(0xFFFF6961));
  });

  double contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  test('text on the hero card and the red amounts reach 4.5:1', () {
    for (final c in [AppColors.light, AppColors.dark]) {
      final secondary = Color.alphaBlend(c.onHeroSecondary, c.hero);
      expect(contrast(secondary, c.hero), greaterThanOrEqualTo(4.5));
      expect(contrast(c.expense, c.card), greaterThanOrEqualTo(4.5));
      expect(contrast(c.income, c.card), greaterThanOrEqualTo(4.5));
    }
  });

  test('a warning reads at 4.5:1 on its fill and on a sheet', () {
    for (final c in [AppColors.light, AppColors.dark]) {
      final sheet = Color.alphaBlend(c.sheet, c.canvas);
      for (final behind in [c.warningFill, sheet, c.sheetCell]) {
        expect(contrast(c.warning, behind), greaterThanOrEqualTo(4.5));
      }
    }
    expect(AppColors.light.warning, const Color(0xFF805300));
    expect(AppColors.light.warningFill, const Color(0xFFFFF3D1));
    expect(AppColors.dark.warning, const Color(0xFFFFD466));
    expect(AppColors.dark.warningFill, const Color(0xFF453A16));
    expect(
      AppColors.light.copyWith(warning: AppColors.dark.warning),
      isNot(AppColors.light),
    );
  });

  test('type scale follows the spec', () {
    final t = buildAppTheme(Brightness.light).textTheme;
    expect(t.headlineLarge!.fontFamily, 'PlusJakartaSans');
    expect(t.headlineLarge!.fontSize, 32);
    expect(t.headlineLarge!.height, closeTo(38 / 32, 0.001));
    expect(t.headlineLarge!.fontWeight, FontWeight.w800);
    expect(t.headlineLarge!.letterSpacing, -0.9);
    expect(t.displayLarge!.fontSize, 44);
    expect(t.displayLarge!.fontWeight, FontWeight.w800);
    expect(t.bodyLarge!.fontSize, 16);
    expect(t.bodyLarge!.color, AppColors.light.ink);
    expect(t.bodySmall!.fontSize, 13);
    expect(t.bodySmall!.fontWeight, FontWeight.w500);
    expect(t.bodySmall!.color, AppColors.light.ink2);
    expect(t.labelSmall!.fontSize, 11);
    expect(AppTypography.monthName.fontWeight, FontWeight.w800);
  });

  test('money style uses tabular figures', () {
    expect(
      AppTypography.money(AppTypography.body).fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  test('overlay icons follow the brightness', () {
    expect(
      overlayStyleFor(Brightness.light).statusBarIconBrightness,
      Brightness.dark,
    );
    expect(
      overlayStyleFor(Brightness.dark).statusBarIconBrightness,
      Brightness.light,
    );
  });

  group('floating action button', () {
    for (final brightness in Brightness.values) {
      final c = brightness == Brightness.light
          ? AppColors.light
          : AppColors.dark;
      test('${brightness.name}: opaque selected fill, onSelected glyph', () {
        final fab = buildAppTheme(brightness).floatingActionButtonTheme;
        expect(fab.backgroundColor, c.selected);
        expect(fab.backgroundColor!.a, 1.0);
        expect(fab.foregroundColor, c.onSelected);
      });

      testWidgets('${brightness.name}: a pumped extended FAB is opaque', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(brightness),
            home: Scaffold(
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () {},
                label: const Text('Tambah'),
              ),
            ),
          ),
        );
        final material = tester.widget<Material>(
          find.descendant(
            of: find.byType(FloatingActionButton),
            matching: find.byType(Material),
          ),
        );
        expect(material.color, c.selected);
        expect(material.color!.a, 1.0);
      });
    }
  });

  testWidgets('the Plus Jakarta Sans license is registered', (tester) async {
    registerFontLicenses();
    final entries = await tester.runAsync(
      () => LicenseRegistry.licenses.toList(),
    );
    expect(entries!.where((e) => e.packages.contains('Inter')), isEmpty);
    final inter = entries
        .where((e) => e.packages.contains('Plus Jakarta Sans'))
        .toList();
    expect(inter, hasLength(1));
    expect(
      inter.single.paragraphs.map((p) => p.text).join(' '),
      contains('SIL Open Font License'),
    );
  });

  test('a ticked checkbox uses selected and onSelected in both modes', () {
    for (final (brightness, c) in [
      (Brightness.light, AppColors.light),
      (Brightness.dark, AppColors.dark),
    ]) {
      final box = buildAppTheme(brightness).checkboxTheme;
      expect(box.fillColor!.resolve({WidgetState.selected}), c.selected);
      expect(box.fillColor!.resolve({})!.a, 0);
      expect(box.checkColor!.resolve({WidgetState.selected}), c.onSelected);
      expect(box.side, BorderSide(color: c.ink2, width: 1.5));
      expect(
        box.shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      );
    }
  });

  test('segmented button text uses the segment style', () {
    final style = buildAppTheme(Brightness.light)
        .segmentedButtonTheme
        .style!
        .textStyle!
        .resolve({})!;
    expect(style.fontFamily, 'PlusJakartaSans');
    expect(style.fontSize, 14);
    expect(style.height, closeTo(18 / 14, 0.001));
    expect(style.fontWeight, FontWeight.w700);
    expect(style.letterSpacing, -0.1);
  });
}
