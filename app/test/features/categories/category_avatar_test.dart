import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/features/categories/presentation/category_avatar.dart';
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
}
