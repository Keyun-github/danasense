import 'package:danasense/core/widgets/signed_rupiah_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/theme_harness.dart';

void main() {
  final changes = <bool>[];
  setUp(changes.clear);

  Future<TextEditingController> pump(
    WidgetTester tester, {
    String digits = '50',
    Size size = const Size(400, 800),
  }) async {
    final controller = TextEditingController(text: digits);
    addTearDown(controller.dispose);
    var negative = false;
    await pumpThemed(
      tester,
      Align(
        alignment: Alignment.topCenter,
        child: StatefulBuilder(
          builder: (context, setState) => SignedRupiahField(
            controller: controller,
            label: 'Pembulatan',
            negative: negative,
            onChanged: (value) {
              changes.add(value);
              setState(() => negative = value);
            },
          ),
        ),
      ),
      size: size,
    );
    return controller;
  }

  testWidgets('Minus changes the sign and the prefix, and back', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Rp'), findsOneWidget);
    await tester.tap(find.text('Minus'));
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(find.text('-Rp'), findsOneWidget);
    await tester.tap(find.text('Minus'));
    await tester.pumpAndSettle();
    expect(changes, [true, false]);
    expect(find.text('Rp'), findsOneWidget);
  });

  testWidgets('typing keeps the sign and reports the change', (tester) async {
    final controller = await pump(tester, digits: '');
    await tester.tap(find.text('Minus'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1250');
    expect(controller.text, '1.250');
    expect(changes, [true, true]);
  });

  testWidgets('the sign is announced as a switch', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(find.byKey(const Key('minus'))),
      isSemantics(
        label: 'Minus',
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text('Minus'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byKey(const Key('minus'))),
      isSemantics(label: 'Minus', hasToggledState: true, isToggled: true),
    );
    semantics.dispose();
  });

  testWidgets('200% text on a 320 px screen: nothing overflows', (
    tester,
  ) async {
    useTextScale(tester, 2);
    await pump(
      tester,
      digits: '999.999.999.999.999',
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const Key('minus'))).height,
      greaterThanOrEqualTo(48),
    );
  });
}
