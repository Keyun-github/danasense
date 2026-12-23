import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_typography.dart';
import 'package:danasense/core/widgets/date_time_field.dart';
import 'package:danasense/core/widgets/rupiah_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/theme_harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final value = DateTime(2026, 12, 19, 14, 5);
  final changed = <DateTime>[];
  setUp(changed.clear);

  Future<void> pump(
    WidgetTester tester, {
    String? helperText,
    String? errorText,
    DateTime? picked,
  }) => pumpThemed(
    tester,
    Align(
      alignment: Alignment.topCenter,
      child: DateTimeField(
        label: 'Tanggal',
        value: value,
        lastDate: DateTime(2027, 12, 19),
        onChanged: changed.add,
        helperText: helperText,
        errorText: errorText,
        pick: (_, _) async => picked,
      ),
    ),
  );

  testWidgets('onClosed is called once, whether a time is picked or not', (
    tester,
  ) async {
    DateTime? picked = DateTime(2026, 12, 1, 8);
    final events = <String>[];
    await pumpThemed(
      tester,
      DateTimeField(
        label: 'Tanggal',
        value: value,
        lastDate: DateTime(2027, 12, 19),
        onChanged: (_) => events.add('changed'),
        onClosed: () => events.add('closed'),
        pick: (_, _) async => picked,
      ),
    );
    await tester.tap(find.byType(DateTimeField));
    await tester.pump();
    expect(events, ['changed', 'closed']);

    picked = null;
    events.clear();
    await tester.tap(find.byType(DateTimeField));
    await tester.pump();
    expect(events, ['closed']);
  });

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  testWidgets(
    'a picker row: label left, the time in ink2 and a chevron right',
    (tester) async {
      await pump(tester);
      expect(find.text('Tanggal'), findsOneWidget);
      expect(find.text('19 Des 2026, 14.05'), findsOneWidget);
      expect(colorOf(tester, '19 Des 2026, 14.05'), AppColors.light.ink2);
      final chevron = tester.widget<Icon>(
        find.byIcon(Icons.chevron_right_rounded),
      );
      expect(chevron.color, AppColors.light.ink3);
      expect(
        tester.getTopLeft(find.text('Tanggal')).dx,
        lessThan(tester.getTopLeft(find.text('19 Des 2026, 14.05')).dx),
      );
      expect(find.byType(InputDecorator), findsNothing);
      expect(
        tester.getSize(find.byType(DateTimeField)).height,
        greaterThanOrEqualTo(52),
      );
    },
  );

  testWidgets('the time and chevron sit at the right edge', (tester) async {
    await pump(tester);
    final chevron = tester.getRect(find.byIcon(Icons.chevron_right_rounded));
    expect(chevron.right, 400 - 16);
    expect(
      tester.getRect(find.text('19 Des 2026, 14.05')).right,
      chevron.left - 4,
    );
    expect(tester.getRect(find.text('Tanggal')).left, 16);
  });

  testWidgets('200% text on 360 dp: label and time fit', (tester) async {
    useTextScale(tester, 2);
    await pumpThemed(
      tester,
      Align(
        alignment: Alignment.topCenter,
        child: DateTimeField(
          label: 'Per tanggal saldo awal',
          value: value,
          lastDate: DateTime(2027, 12, 19),
          onChanged: changed.add,
        ),
      ),
      size: const Size(360, 800),
    );
    expect(tester.takeException(), isNull);
    final time = tester.getRect(find.text('19 Des 2026, 14.05'));
    expect(time.right, lessThanOrEqualTo(360 - 16));
    expect(
      tester.getRect(find.text('Per tanggal saldo awal')).right,
      lessThanOrEqualTo(time.left),
    );
  });

  testWidgets('a tap picks a time, without seconds', (tester) async {
    await pump(tester, picked: DateTime(2026, 12, 18, 9, 30, 45));
    await tester.tap(find.byType(DateTimeField));
    await tester.pumpAndSettle();
    expect(changed, [DateTime(2026, 12, 18, 9, 30)]);
  });

  testWidgets('cancelling keeps the value', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(DateTimeField));
    await tester.pumpAndSettle();
    expect(changed, isEmpty);
  });

  testWidgets('the helper shows under the row in caption ink2', (tester) async {
    await pump(tester, helperText: 'Penjelasan');
    expect(
      tester.getTopLeft(find.text('Penjelasan')).dy,
      greaterThan(tester.getBottomLeft(find.text('Tanggal')).dy),
    );
    final style = tester.widget<Text>(find.text('Penjelasan')).style!;
    expect(style.fontSize, AppTypography.caption.fontSize);
    expect(style.color, AppColors.light.ink2);
  });

  testWidgets('an error replaces the helper, in danger', (tester) async {
    await pump(tester, helperText: 'Penjelasan', errorText: 'Salah');
    expect(find.text('Penjelasan'), findsNothing);
    expect(colorOf(tester, 'Salah'), AppColors.light.danger);
  });

  group('RupiahField', () {
    Future<void> pumpField(WidgetTester tester, {bool borderless = false}) =>
        pumpThemed(
          tester,
          Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 200,
              child: RupiahField(
                controller: TextEditingController(text: '43.000'),
                label: 'Jumlah',
                borderless: borderless,
              ),
            ),
          ),
        );

    testWidgets('outlined, with a label, by default', (tester) async {
      await pumpField(tester);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration!.labelText, 'Jumlah');
      expect(field.decoration!.border, isA<OutlineInputBorder>());
      expect(field.textAlign, TextAlign.start);
    });

    testWidgets('borderless: the label stays, no border, no fill, tabular '
        'figures', (tester) async {
      await pumpField(tester, borderless: true);
      final field = tester.widget<TextField>(find.byType(TextField));
      final decoration = field.decoration!;
      expect(decoration.labelText, 'Jumlah');
      expect(decoration.floatingLabelBehavior, FloatingLabelBehavior.always);
      expect(decoration.hintText, '0');
      expect(decoration.prefixText, 'Rp');
      expect(decoration.border, InputBorder.none);
      expect(decoration.enabledBorder, InputBorder.none);
      expect(decoration.focusedBorder, InputBorder.none);
      expect(decoration.filled, isFalse);
      expect(decoration.isDense, isTrue);
      expect(field.textAlign, TextAlign.start);
      expect(
        field.style!.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });
  });
}
