import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/glass/glass_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

ShapeDecoration fill(WidgetTester t) =>
    t.widget<DecoratedBox>(find.byKey(const ValueKey('glass-fill'))).decoration
        as ShapeDecoration;

Widget box({
  GlassLevel level = GlassLevel.glass,
  bool blur = false,
  bool floating = false,
}) => Center(
  child: GlassSurface(
    level: level,
    blur: blur,
    floating: floating,
    child: const SizedBox(width: 100, height: 50),
  ),
);

void main() {
  testWidgets('blur: true blurs what is behind', (tester) async {
    await pumpThemed(tester, box(blur: true));
    expect(
      find.descendant(
        of: find.byType(GlassSurface),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
  });

  testWidgets('blur: false paints the same fill without blur', (tester) async {
    await pumpThemed(tester, box());
    expect(find.byType(BackdropFilter), findsNothing);
    expect(fill(tester).color, AppColors.light.glassFill);
    expect(
      (fill(tester).shape as OutlinedBorder).side.color,
      AppColors.light.glassBorder,
    );
  });

  testWidgets('each level has its own fill', (tester) async {
    await pumpThemed(tester, box(level: GlassLevel.strong));
    expect(fill(tester).color, AppColors.light.strongFill);
    await pumpThemed(tester, box(level: GlassLevel.frost));
    expect(fill(tester).color, AppColors.light.frostFill);
  });

  testWidgets('dark mode uses the dark fill', (tester) async {
    useDarkMode(tester);
    await pumpThemed(tester, box());
    expect(fill(tester).color, AppColors.dark.glassFill);
  });

  testWidgets('high contrast: solid, no blur, firmer border', (tester) async {
    useHighContrast(tester);
    await pumpThemed(tester, box(blur: true, floating: true));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(fill(tester).color, AppColors.light.solidSurface);
    expect(fill(tester).color!.a, 1.0);
    expect((fill(tester).shape as OutlinedBorder).side.width, 1);
  });

  testWidgets('floating adds a soft shadow', (tester) async {
    await pumpThemed(tester, box(floating: true));
    final shadows = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(GlassSurface),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((b) => b.decoration)
        .whereType<ShapeDecoration>()
        .expand((d) => d.shadows ?? const <BoxShadow>[]);
    expect(shadows, isNotEmpty);
  });
}
