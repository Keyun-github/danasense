import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/solid/solid_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

ShapeDecoration fill(WidgetTester t) =>
    t.widget<DecoratedBox>(find.byKey(const ValueKey('solid-fill'))).decoration
        as ShapeDecoration;

OutlinedBorder shape(WidgetTester t) => fill(t).shape as OutlinedBorder;

void main() {
  testWidgets('card fill with a 1-dp card border, never blurred', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const Center(child: SolidSurface(child: SizedBox(width: 80, height: 40))),
    );
    expect(fill(tester).color, AppColors.light.card);
    expect(shape(tester).side.color, AppColors.light.cardBorder);
    expect(shape(tester).side.width, 1);
    expect(fill(tester).shadows, anyOf(isNull, isEmpty));
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('a custom colour without border', (tester) async {
    await pumpThemed(
      tester,
      Center(
        child: SolidSurface(
          color: AppColors.light.roundButton,
          bordered: false,
          child: const SizedBox(width: 80, height: 40),
        ),
      ),
    );
    expect(fill(tester).color, AppColors.light.roundButton);
    expect(shape(tester).side, BorderSide.none);
  });

  testWidgets('high contrast: always a firm border', (tester) async {
    useHighContrast(tester);
    await pumpThemed(
      tester,
      const Center(
        child: SolidSurface(
          bordered: false,
          child: SizedBox(width: 80, height: 40),
        ),
      ),
    );
    expect(shape(tester).side.color, AppColors.light.firmBorder);
    expect(shape(tester).side.width, 1);
  });

  testWidgets('dark mode uses the dark card', (tester) async {
    useDarkMode(tester);
    await pumpThemed(
      tester,
      const Center(child: SolidSurface(child: SizedBox(width: 80, height: 40))),
    );
    expect(fill(tester).color, AppColors.dark.card);
  });
}
