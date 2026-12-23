import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/solid/archived_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

void main() {
  const section = ArchivedSection(
    count: 2,
    children: [Text('Lama'), Text('Kuno')],
  );
  Finder header() => find.text('Diarsipkan (2)');

  Future<void> toggle(WidgetTester tester) async {
    await tester.tap(header());
    await tester.pumpAndSettle();
  }

  testWidgets('starts closed and toggles its rows', (tester) async {
    await pumpThemed(tester, section);
    expect(find.text('Lama'), findsNothing);
    await toggle(tester);
    expect(find.text('Lama'), findsOneWidget);
    expect(find.text('Kuno'), findsOneWidget);
    await toggle(tester);
    expect(find.text('Lama'), findsNothing);
  });

  testWidgets('tells TalkBack it is a button and whether it is open', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpThemed(tester, section);
    expect(
      tester.getSemantics(header()),
      isSemantics(
        isButton: true,
        hasExpandedState: true,
        isExpanded: false,
        hasTapAction: true,
      ),
    );
    await toggle(tester);
    expect(tester.getSemantics(header()), isSemantics(isExpanded: true));
    semantics.dispose();
  });

  testWidgets('the chevron turns, at once under reduce motion', (tester) async {
    AnimatedRotation chevron() =>
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation));
    await pumpThemed(tester, section);
    expect(chevron().turns, 0);
    expect(chevron().duration, const Duration(milliseconds: 200));
    await toggle(tester);
    expect(chevron().turns, 0.5);

    useReduceMotion(tester);
    await tester.pump();
    expect(chevron().duration, Duration.zero);
  });

  testWidgets('high contrast draws the card border in firmBorder', (
    tester,
  ) async {
    useHighContrast(tester);
    await pumpThemed(tester, section);
    final box = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('solid-fill')),
    );
    final shape = (box.decoration as ShapeDecoration).shape as OutlinedBorder;
    expect(shape.side.color, AppColors.light.firmBorder);
  });
}
