import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/features/scan/domain/receipt_draft.dart';
import 'package:danasense/features/scan/presentation/receipt_item_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

void main() {
  final done = find.widgetWithText(FilledButton, 'Selesai');
  final name = find.byKey(const Key('item-name'));
  final quantity = find.byKey(const Key('item-quantity'));
  final price = find.byKey(const Key('item-price'));

  late ItemEdit? result;
  late bool closed;

  Future<void> open(
    WidgetTester tester, {
    ReceiptItem? item,
    Size size = const Size(400, 900),
  }) async {
    result = null;
    closed = false;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await editItem(
                context,
                item: item,
                key: item?.key ?? 7,
                categories: [
                  testCategory(id: 'makan', name: 'Makan'),
                  testCategory(id: 'lama', name: 'Lama', archived: true),
                ],
              );
              closed = true;
            },
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
  }

  Future<ReceiptItem> finish(WidgetTester tester) async {
    await tester.tap(done);
    await tester.pumpAndSettle();
    return (result! as ItemSaved).item;
  }

  bool canFinish(WidgetTester tester) =>
      tester.widget<FilledButton>(done).onPressed != null;

  String textOf(WidgetTester tester, Finder field) => tester
      .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      )
      .controller
      .text;

  const sugar = ReceiptItem(
    key: 3,
    name: 'Gula',
    quantity: 375,
    unitPrice: 16000,
    amount: 6000,
    categoryId: 'makan',
    doubtful: true,
  );

  testWidgets('starts with the item, and gives it back unchanged', (
    tester,
  ) async {
    await open(tester, item: sugar);
    expect(find.text('Ubah barang'), findsOneWidget);
    expect(textOf(tester, name), 'Gula');
    expect(textOf(tester, quantity), '0,375');
    expect(textOf(tester, price), '6.000');
    expect(find.text('Makan'), findsOneWidget);
    expect(await finish(tester), sugar.copyWith(doubtful: false));
  });

  testWidgets('a new item', (tester) async {
    await open(tester);
    expect(find.text('Tambah barang'), findsOneWidget);
    expect(textOf(tester, quantity), '1');
    expect(find.text('Hapus barang'), findsNothing);
    expect(canFinish(tester), isFalse);
    await tester.enterText(name, '   ');
    await tester.pump();
    expect(canFinish(tester), isFalse);
    await tester.enterText(name, ' Es teh ');
    await tester.pump();
    expect(
      await finish(tester),
      const ReceiptItem(key: 7, name: 'Es teh', quantity: 1000, amount: 0),
    );
  });

  testWidgets('a quantity that cannot be read', (tester) async {
    await open(tester, item: sugar);
    for (final wrong in ['', '0', '1,2345', '2 kg']) {
      await tester.enterText(quantity, wrong);
      await tester.pump();
      expect(canFinish(tester), isFalse, reason: '"$wrong"');
      expect(find.text('Isi angka, misalnya 2 atau 0,375.'), findsOneWidget);
    }
    await tester.enterText(quantity, '1.5');
    await tester.pump();
    expect(find.text('Isi angka, misalnya 2 atau 0,375.'), findsNothing);
    expect((await finish(tester)).quantity, 1500);
  });

  testWidgets('a returned item: the price below zero', (tester) async {
    await open(tester, item: sugar.copyWith(amount: -6000));
    expect(find.text('-Rp'), findsOneWidget);
    await tester.tap(find.byKey(const Key('minus')));
    await tester.pump();
    expect((await finish(tester)).amount, 6000);

    await open(tester, item: sugar);
    await tester.tap(find.byKey(const Key('minus')));
    await tester.pump();
    expect((await finish(tester)).amount, -6000);
  });

  testWidgets('✕ and back give nothing, "Hapus barang" says so', (
    tester,
  ) async {
    await open(tester, item: sugar);
    await tester.enterText(name, 'Salah');
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();
    expect((closed, result), (true, null));

    await open(tester, item: sugar);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect((closed, result), (true, null));

    await open(tester, item: sugar);
    await tester.tap(find.text('Hapus barang'));
    await tester.pumpAndSettle();
    expect(result, isA<ItemDeleted>());
  });

  testWidgets('archived categories are not offered', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('item-category')));
    await tester.pumpAndSettle();
    expect(find.text('Makan'), findsOneWidget);
    expect(find.textContaining('Lama'), findsNothing);
  });

  testWidgets('a small screen with large text', (tester) async {
    useTextScale(tester, 2);
    await open(
      tester,
      item: sugar.copyWith(amount: 999999999999999),
      size: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
  });
}
