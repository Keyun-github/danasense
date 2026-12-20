import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/glass/ambient_background.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

List<Color> gradientStarts(WidgetTester t) => t
    .widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(AmbientBackground),
        matching: find.byType(DecoratedBox),
      ),
    )
    .map((b) => (b.decoration as BoxDecoration).gradient)
    .whereType<RadialGradient>()
    .map((g) => g.colors.first)
    .toList();

void main() {
  testWidgets('light: canvas and the two light gradient colors', (
    tester,
  ) async {
    await pumpThemed(tester, const AmbientBackground(child: SizedBox.expand()));
    expect(gradientStarts(tester), [
      AppColors.light.gradientA,
      AppColors.light.gradientB,
    ]);
    expect(
      find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == AppColors.light.canvas,
      ),
      findsOneWidget,
    );
  });

  testWidgets('dark: the dark gradient colors', (tester) async {
    useDarkMode(tester);
    await pumpThemed(tester, const AmbientBackground(child: SizedBox.expand()));
    expect(gradientStarts(tester), [
      AppColors.dark.gradientA,
      AppColors.dark.gradientB,
    ]);
  });

  testWidgets('the child gets the taps', (tester) async {
    var taps = 0;
    await pumpThemed(
      tester,
      AmbientBackground(
        child: Center(
          child: TextButton(onPressed: () => taps++, child: const Text('Uji')),
        ),
      ),
    );
    await tester.tap(find.text('Uji'));
    expect(taps, 1);
  });

  testWidgets('the glows hold full strength to 45% then fade to nothing', (
    tester,
  ) async {
    await pumpThemed(tester, const AmbientBackground(child: SizedBox.expand()));
    final mask = AmbientBackground.fadeMask;
    expect(mask.colors, [
      const Color(0xFFFFFFFF),
      const Color(0xFFFFFFFF),
      const Color(0x00FFFFFF),
    ]);
    expect(mask.stops, [0, 0.45, 1]);
    expect(
      tester.widget<ShaderMask>(find.byType(ShaderMask)).blendMode,
      BlendMode.dstIn,
    );
  });
}
