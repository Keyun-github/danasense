import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/glass/glass_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

ShapeDecoration fill(WidgetTester t) =>
    t.widget<DecoratedBox>(find.byKey(const ValueKey('glass-fill'))).decoration
        as ShapeDecoration;

Widget box({
  GlassLevel level = GlassLevel.strong,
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

Iterable<BoxShadow> shadowsOf(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(GlassSurface),
        matching: find.byType(DecoratedBox),
      ),
    )
    .map((b) => b.decoration)
    .whereType<ShapeDecoration>()
    .expand((d) => d.shadows ?? const <BoxShadow>[]);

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

  testWidgets('blur: false paints no blur', (tester) async {
    await pumpThemed(tester, box());
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('each level has its own fill and border', (tester) async {
    for (final (level, fillColor, border) in [
      (GlassLevel.dark, AppColors.light.tabBar, AppColors.light.tabBarBorder),
      (GlassLevel.strong, AppColors.light.menu, AppColors.light.menuBorder),
    ]) {
      await pumpThemed(tester, box(level: level));
      expect(fill(tester).color, fillColor);
      expect((fill(tester).shape as OutlinedBorder).side.color, border);
      expect((fill(tester).shape as OutlinedBorder).side.width, 0.5);
    }
    await pumpThemed(tester, box(level: GlassLevel.canvas));
    expect(fill(tester).color, AppColors.light.compactBar);
    expect(
      (fill(tester).shape as OutlinedBorder).side,
      BorderSide.none.copyWith(strokeAlign: BorderSide.strokeAlignInside),
    );
  });

  testWidgets('floating shadows per level', (tester) async {
    await pumpThemed(tester, box(level: GlassLevel.dark, floating: true));
    var shadow = shadowsOf(tester).single;
    expect(shadow.color, AppColors.light.tabBarShadow);
    expect(shadow.blurRadius, 34);
    expect(shadow.offset, const Offset(0, 14));

    await pumpThemed(tester, box(level: GlassLevel.strong, floating: true));
    shadow = shadowsOf(tester).single;
    expect(shadow.color, AppColors.light.menuShadow);
    expect(shadow.blurRadius, 60);
    expect(shadow.offset, const Offset(0, 24));

    await pumpThemed(tester, box(level: GlassLevel.canvas, floating: true));
    expect(shadowsOf(tester), isEmpty);
  });

  testWidgets('the dark level has a top sheen', (tester) async {
    await pumpThemed(tester, box(level: GlassLevel.dark));
    final gradients = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byKey(const ValueKey('glass-fill')),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((b) => b.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.gradient != null);
    expect(gradients, hasLength(1));
  });

  testWidgets('high contrast: opaque, firm border, no blur, no shadow', (
    tester,
  ) async {
    useHighContrast(tester);
    await pumpThemed(
      tester,
      box(level: GlassLevel.dark, blur: true, floating: true),
    );
    expect(fill(tester).color, AppColors.light.tabBarSolid);
    expect(fill(tester).color!.a, 1.0);
    expect(
      (fill(tester).shape as OutlinedBorder).side.color,
      AppColors.light.firmBorder,
    );
    expect((fill(tester).shape as OutlinedBorder).side.width, 1);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(shadowsOf(tester), isEmpty);
    await pumpThemed(tester, box(level: GlassLevel.strong, blur: true));
    expect(fill(tester).color, AppColors.light.card);
    await pumpThemed(tester, box(level: GlassLevel.canvas, blur: true));
    expect(fill(tester).color, AppColors.light.card);
  });

  testWidgets('dark mode uses the dark fill', (tester) async {
    useDarkMode(tester);
    await pumpThemed(tester, box());
    expect(fill(tester).color, AppColors.dark.menu);
  });
}
