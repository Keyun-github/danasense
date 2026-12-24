import 'package:danasense/core/widgets/choice_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/real_font.dart';
import '../../helpers/theme_harness.dart';

void main() {
  const choices = [
    Choice('bca', 'BCA', trailing: ' · Rp1.250.000'),
    Choice('go', 'GoPay'),
  ];
  final picked = <String>[];

  setUp(picked.clear);

  Future<void> pump(
    WidgetTester tester, {
    String? value = 'bca',
    List<Choice<String>> list = choices,
    bool compact = false,
    Widget? leading,
    Size size = const Size(400, 800),
  }) => pumpThemed(
    tester,
    Align(
      alignment: Alignment.topCenter,
      child: ChoiceField<String>(
        label: 'Dompet',
        value: value,
        choices: list,
        onChanged: picked.add,
        compact: compact,
        leading: leading,
      ),
    ),
    size: size,
  );

  testWidgets('row: label left, chosen value and trailing right, chevron', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Dompet'), findsOneWidget);
    expect(find.text('BCA'), findsOneWidget);
    expect(find.text(' · Rp1.250.000'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Dompet')).dx,
      lessThan(tester.getTopLeft(find.text('BCA')).dx),
    );
    expect(
      tester.getSize(find.byType(ChoiceField<String>)).height,
      greaterThanOrEqualTo(52),
    );
  });

  testWidgets('row: the value and chevron sit at the right edge', (
    tester,
  ) async {
    await pump(tester, value: 'go');
    // 16 dp padding at each side of the 400-dp row.
    expect(
      tester.getRect(find.byIcon(Icons.chevron_right_rounded)).right,
      400 - 16,
    );
    expect(
      tester.getRect(find.text('GoPay')).right,
      tester.getRect(find.byIcon(Icons.chevron_right_rounded)).left - 4,
    );
    expect(tester.getRect(find.text('Dompet')).left, 16);
  });

  testWidgets('nothing chosen shows only the label and the chevron', (
    tester,
  ) async {
    await pump(tester, value: null);
    expect(find.text('BCA'), findsNothing);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
  });

  testWidgets('a tap opens the glass menu at the current choice', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byType(ChoiceField<String>));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('glass-menu')), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.tap(find.text('GoPay').last);
    await tester.pumpAndSettle();
    expect(picked, ['go']);
  });

  testWidgets('dismissing keeps the value', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(ChoiceField<String>));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 790));
    await tester.pumpAndSettle();
    expect(picked, isEmpty);
    expect(find.byKey(const ValueKey('glass-menu')), findsNothing);
  });

  testWidgets('no choices: disabled, no chevron, no menu', (tester) async {
    await pump(tester, list: const [], value: null);
    expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    await tester.tap(find.byType(ChoiceField<String>));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('glass-menu')), findsNothing);
  });

  testWidgets('compact: leading, value, small chevron, 48 dp tall', (
    tester,
  ) async {
    await pump(tester, compact: true, leading: const Icon(Icons.wallet));
    expect(find.byIcon(Icons.wallet), findsOneWidget);
    expect(find.text('BCA'), findsOneWidget);
    expect(find.text('Dompet'), findsNothing);
    final chevron = find.byIcon(Icons.keyboard_arrow_down_rounded);
    expect(chevron, findsOneWidget);
    expect(tester.widget<Icon>(chevron).size, 16);
    expect(
      tester.getSize(find.byType(ChoiceField<String>)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('compact with nothing chosen shows the label', (tester) async {
    await pump(tester, compact: true, value: null);
    expect(find.text('Dompet'), findsOneWidget);
  });

  testWidgets('announces label and value as a button', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(find.byType(ChoiceField<String>)),
      matchesSemantics(
        label: 'Dompet',
        value: 'BCA',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('200% text on 360 dp: long value ellipsizes, trailing whole', (
    tester,
  ) async {
    useTextScale(tester, 2);
    await pump(
      tester,
      value: 'x',
      size: const Size(360, 800),
      list: const [
        Choice(
          'x',
          'Dompet tabungan jangka panjang yang namanya sangat panjang',
          trailing: ' · Rp1.250.000',
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text(' · Rp1.250.000'), findsOneWidget);
    final trailing = tester.getRect(find.text(' · Rp1.250.000'));
    expect(trailing.right, lessThanOrEqualTo(360));
    expect(trailing.left, greaterThanOrEqualTo(0));
  });

  group('with the app font', () {
    setUpAll(loadAppFont);

    testWidgets('200% text on 360 dp: the value moves under the label before '
        'its trailing shrinks', (tester) async {
      useTextScale(tester, 2);
      await pump(tester, size: const Size(360, 800));
      final trailing = find.text(' · Rp1.250.000');
      expect(
        tester.getRect(trailing).top,
        greaterThanOrEqualTo(tester.getRect(find.text('Dompet')).bottom),
      );
      expect(
        tester.getRect(trailing).height,
        greaterThan(tester.getSize(trailing).height * 0.8),
      );
      expect(tester.getSize(find.text('BCA')).width, greaterThan(40));
      await tester.tap(trailing);
      await tester.pumpAndSettle();
      expect(find.text('GoPay'), findsOneWidget);
    });

    testWidgets('200% text on 360 dp: a word of the label never breaks', (
      tester,
    ) async {
      useTextScale(tester, 2);
      await pumpThemed(
        tester,
        // The room of a row inside a form cell.
        Center(
          child: SizedBox(
            width: 312,
            child: ChoiceField<String>(
              label: 'Kategori',
              value: null,
              placeholder: 'Pilih kategori',
              choices: choices,
              onChanged: picked.add,
            ),
          ),
        ),
        size: const Size(360, 800),
      );
      final label = tester.getRect(find.text('Kategori'));
      final value = tester.getRect(find.text('Pilih kategori'));
      expect(value.top, greaterThanOrEqualTo(label.bottom));
      expect(label.height, lessThan(60), reason: 'one line');
    });
  });

  testWidgets('without a value it can say what to choose', (tester) async {
    await pumpThemed(
      tester,
      Column(
        children: [
          for (final value in [null, 'a'])
            ChoiceField<String>(
              label: 'Kategori $value',
              value: value,
              placeholder: 'Pilih kategori',
              choices: const [Choice('a', 'Makan')],
              onChanged: (_) {},
            ),
        ],
      ),
    );
    expect(find.text('Pilih kategori'), findsOneWidget);
    expect(find.text('Makan'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Kategori null')),
      isSemantics(label: 'Kategori null', value: 'Pilih kategori'),
    );
  });
}
