import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/features/categories/presentation/category_avatar.dart';
import 'package:danasense/features/categories/presentation/category_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/theme_harness.dart';

void main() {
  const red = Color(0xFFE53935);

  Future<void> pump(WidgetTester tester, {String? color = '#E53935'}) =>
      pumpThemed(
        tester,
        Center(
          child: CategoryAvatar(icon: 'restaurant', color: color),
        ),
      );

  Finder circle() => find.descendant(
    of: find.byType(CategoryAvatar),
    matching: find.byType(DecoratedBox),
  );

  Color? fill(WidgetTester tester) =>
      (tester.widget<DecoratedBox>(circle()).decoration as BoxDecoration).color;

  testWidgets('light: the colour at 14% behind the glyph in that colour', (
    tester,
  ) async {
    await pump(tester);
    expect(fill(tester), red.withValues(alpha: 0.14));
    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(icon.color, red);
    expect(icon.size, 20);
    expect(tester.getSize(circle()), const Size.square(40));
    expect(
      (tester.widget<DecoratedBox>(circle()).decoration as BoxDecoration).shape,
      BoxShape.circle,
    );
  });

  testWidgets('dark: 22%', (tester) async {
    useDarkMode(tester);
    await pump(tester);
    expect(fill(tester), red.withValues(alpha: 0.22));
  });

  testWidgets('no colour: the glyph is ink2', (tester) async {
    await pump(tester, color: null);
    expect(tester.widget<Icon>(find.byType(Icon)).color, AppColors.light.ink2);
  });

  group('every category colour', () {
    double contrast(Color a, Color b) {
      final light = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (light[1] + 0.05) / (light[0] + 0.05);
    }

    for (final hex in kCategoryColors) {
      final stored = categoryColor(hex, const Color(0x00000000));

      test('$hex dark: the glyph reads at 3:1 and keeps its hue', () {
        const colors = AppColors.dark;
        final (:glyph, :fill) = categoryTint(hex, colors, Brightness.dark);
        expect(fill, stored.withValues(alpha: 0.22));
        // List cards and the cells of a form.
        for (final surface in [colors.card, colors.sheetCell]) {
          expect(
            contrast(glyph, Color.alphaBlend(fill, surface)),
            greaterThanOrEqualTo(3),
          );
        }
        expect(
          HSLColor.fromColor(glyph).hue,
          closeTo(HSLColor.fromColor(stored).hue, 3),
        );
      });

      test('$hex light: the glyph is the stored colour', () {
        final (:glyph, :fill) = categoryTint(
          hex,
          AppColors.light,
          Brightness.light,
        );
        expect(glyph, stored);
        expect(fill, stored.withValues(alpha: 0.14));
      });
    }

    test('a colour that already reads in the dark stays as it is', () {
      final (:glyph, fill: _) = categoryTint(
        '#FB8C00',
        AppColors.dark,
        Brightness.dark,
      );
      expect(glyph, const Color(0xFFFB8C00));
    });
  });

  testWidgets('dark: the avatar draws the readable glyph', (tester) async {
    useDarkMode(tester);
    await pump(tester, color: '#5E35B1');
    expect(
      tester.widget<Icon>(find.byType(Icon)).color,
      categoryTint('#5E35B1', AppColors.dark, Brightness.dark).glyph,
    );
  });
}
