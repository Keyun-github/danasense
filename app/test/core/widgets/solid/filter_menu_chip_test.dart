import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/choice_field.dart';
import 'package:danasense/core/widgets/solid/filter_menu_chip.dart';
import 'package:danasense/core/widgets/solid/solid_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

void main() {
  final changes = <String>[];

  Future<void> pumpChip(
    WidgetTester tester, {
    required String? value,
    List<Choice<String>>? choices,
    bool active = false,
  }) async {
    changes.clear();
    var current = value;
    await pumpThemed(
      tester,
      Center(
        child: StatefulBuilder(
          builder: (context, setState) => FilterMenuChip<String>(
            key: const Key('chip'),
            label: 'Dompet',
            active: active,
            value: current,
            choices:
                choices ??
                const [
                  Choice('', 'Semua dompet'),
                  Choice('w2', 'GoPay'),
                  Choice('w3', 'Jago (diarsipkan)'),
                ],
            onChanged: (v) => setState(() {
              current = v;
              changes.add(v);
            }),
          ),
        ),
      ),
    );
  }

  Future<void> choose(WidgetTester tester, String key, String option) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the chosen label; picking a choice calls onChanged', (
    tester,
  ) async {
    await pumpChip(tester, value: '');
    expect(
      find.descendant(
        of: find.byKey(const Key('chip')),
        matching: find.text('Semua dompet'),
      ),
      findsOneWidget,
    );
    await choose(tester, 'chip', 'GoPay');
    expect(changes, ['w2']);
    expect(
      find.descendant(
        of: find.byKey(const Key('chip')),
        matching: find.text('GoPay'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('dismissing the menu leaves the value unchanged', (tester) async {
    await pumpChip(tester, value: 'w2');
    await tester.tap(find.byKey(const Key('chip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('glass-menu')), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('glass-menu')), findsNothing);
    expect(changes, isEmpty);
    expect(
      find.descendant(
        of: find.byKey(const Key('chip')),
        matching: find.text('GoPay'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows its own label when the value is not among the choices', (
    tester,
  ) async {
    await pumpChip(tester, value: 'zzz');
    expect(
      find.descendant(
        of: find.byKey(const Key('chip')),
        matching: find.text('Dompet'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the open menu marks the current choice', (tester) async {
    await pumpChip(tester, value: 'w2');
    await tester.tap(find.byKey(const Key('chip')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('without choices it is disabled', (tester) async {
    await pumpChip(tester, value: null, choices: const []);
    await tester.tap(find.byKey(const Key('chip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('glass-menu')), findsNothing);
  });

  testWidgets('the tap target is 48 dp tall', (tester) async {
    await pumpChip(tester, value: '');
    expect(tester.getSize(find.byKey(const Key('chip'))).height, 48);
  });

  testWidgets('announces its label and the chosen value', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpChip(tester, value: 'w2');
    expect(
      tester.getSemantics(find.byKey(const Key('chip'))),
      isSemantics(label: 'Dompet', value: 'GoPay', isButton: true),
    );
    handle.dispose();
  });

  testWidgets('inactive: white with a border; active: the selected pill', (
    tester,
  ) async {
    await pumpChip(tester, value: '', active: false);
    var surface = tester.widget<SolidSurface>(find.byType(SolidSurface));
    expect(surface.color ?? AppColors.light.card, AppColors.light.card);
    expect(surface.bordered, isTrue);
    expect(surface.borderColor, AppColors.light.chipBorder);
    await pumpChip(tester, value: 'w2', active: true);
    surface = tester.widget<SolidSurface>(find.byType(SolidSurface));
    expect(surface.color, AppColors.light.selected);
    expect(surface.bordered, isFalse);
    expect(
      tester.widget<Text>(find.text('GoPay')).style!.color,
      AppColors.light.onSelected,
    );
  });

  testWidgets('grows with 200% text instead of clipping', (tester) async {
    useTextScale(tester, 2.0);
    await pumpChip(tester, value: '');
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(SolidSurface)).height, greaterThan(44));
  });
}
