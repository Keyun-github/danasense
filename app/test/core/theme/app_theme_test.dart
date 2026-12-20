import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/core/theme/app_typography.dart';
import 'package:danasense/core/theme/font_licenses.dart';
import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('light theme carries the light tokens', () {
    final theme = buildAppTheme(Brightness.light);
    expect(theme.extension<AppColors>(), AppColors.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF2F2F7));
    expect(theme.colorScheme.primary, const Color(0xFF1D1D1F));
    expect(theme.colorScheme.onPrimary, const Color(0xFFFFFFFF));
    expect(theme.colorScheme.error, const Color(0xFFC4001A));
    expect(AppColors.light.income, const Color(0xFF1F7A35));
  });

  test('dark theme carries the dark tokens', () {
    final theme = buildAppTheme(Brightness.dark);
    expect(theme.extension<AppColors>(), AppColors.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF000000));
    expect(theme.colorScheme.primary, const Color(0xFFF5F5F7));
    expect(theme.colorScheme.onPrimary, const Color(0xFF000000));
    expect(theme.colorScheme.error, const Color(0xFFFF6961));
    expect(AppColors.dark.income, const Color(0xFF30D158));
  });

  test('type scale follows the spec', () {
    final t = buildAppTheme(Brightness.light).textTheme;
    expect(t.headlineLarge!.fontSize, 34);
    expect(t.headlineLarge!.height, closeTo(41 / 34, 0.001));
    expect(t.headlineLarge!.fontWeight, FontWeight.w700);
    expect(t.headlineLarge!.letterSpacing, -0.9);
    expect(t.headlineLarge!.fontFamily, 'InterDisplay');
    expect(t.displayLarge!.fontSize, 52);
    expect(t.displayLarge!.fontWeight, FontWeight.w300);
    expect(t.bodyLarge!.fontSize, 17);
    expect(t.bodyLarge!.fontFamily, 'Inter');
    expect(t.bodyLarge!.color, AppColors.light.ink);
    expect(t.bodySmall!.fontSize, 13);
    expect(t.bodySmall!.color, AppColors.light.ink2);
    expect(t.labelSmall!.fontSize, 11);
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
      test('${brightness.name}: opaque accent fill, onAccent glyph', () {
        final fab = buildAppTheme(brightness).floatingActionButtonTheme;
        expect(fab.backgroundColor, c.accent);
        expect(fab.backgroundColor!.a, 1.0);
        expect(fab.foregroundColor, c.onAccent);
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
        expect(material.color, c.accent);
        expect(material.color!.a, 1.0);
      });
    }
  });

  group('segmented button', () {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
      return (hi + 0.05) / (lo + 0.05);
    }

    void check(Brightness brightness, AppColors c, double minContrast) {
      final style = buildAppTheme(brightness).segmentedButtonTheme.style!;
      final selected = style.backgroundColor!.resolve({WidgetState.selected})!;
      final unselected = style.backgroundColor!.resolve({})!;
      expect(selected, c.segmentSelected);
      expect(unselected, c.segmentTrack);
      expect(selected.a, 1.0);
      final s = Color.alphaBlend(selected, c.canvas);
      final u = Color.alphaBlend(unselected, c.canvas);
      expect(s.computeLuminance(), greaterThan(u.computeLuminance()));
      expect(contrast(s, u), greaterThanOrEqualTo(minContrast));
    }

    test('dark: the selected segment is visibly lighter', () {
      expect(AppColors.dark.segmentSelected, const Color(0xFF636366));
      check(Brightness.dark, AppColors.dark, 2.0);
    });

    test('light: the selected segment is visibly lighter', () {
      expect(AppColors.light.segmentSelected, const Color(0xFFFFFFFF));
      check(Brightness.light, AppColors.light, 1.2);
    });
  });

  testWidgets('the Inter license is registered', (tester) async {
    registerFontLicenses();
    final entries = await tester.runAsync(
      () => LicenseRegistry.licenses.toList(),
    );
    final inter = entries!.where((e) => e.packages.contains('Inter')).toList();
    expect(inter, hasLength(1));
    expect(
      inter.single.paragraphs.map((p) => p.text).join(' '),
      contains('SIL Open Font License'),
    );
  });
}
