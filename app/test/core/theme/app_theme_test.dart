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
