import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/core/widgets/glass/large_title_scaffold.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/categories/domain/category_templates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

void main() {
  late FakeCategoryRepository categories;
  final add = find.widgetWithText(FilledButton, 'Tambah');

  Future<void> openTemplates(
    WidgetTester tester,
    List<Category> existing,
  ) async {
    categories = FakeCategoryRepository(initial: existing);
    await pumpApp(
      tester,
      wallets: FakeWalletRepository(initial: [testWallet(isPrimary: true)]),
      categories: categories,
    );
    await tester.tap(find.byKey(const ValueKey('tab-Kategori')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah dari template'));
    await tester.pumpAndSettle();
  }

  Finder row(String key) => find.byKey(Key('select-$key'));

  Future<void> tick(WidgetTester tester, String key) async {
    // Mid-screen: at the top, the collapsed title bar covers the row.
    await Scrollable.ensureVisible(tester.element(row(key)), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(row(key));
    await tester.pumpAndSettle();
  }

  bool isTicked(WidgetTester tester, String key) =>
      tester.widget<CheckboxListTile>(row(key)).value!;

  testWidgets('offers only what is missing', (tester) async {
    await openTemplates(tester, [testCategory()]);
    expect(row('tpl:expense:Makan & Minum'), findsNothing);
    expect(
      find.descendant(
        of: row('tpl:expense:Makan & Minum/Makan di luar'),
        matching: find.text('Sub dari Makan & Minum'),
      ),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(add).onPressed, isNull);
  });

  testWidgets('adds the ticked templates in one batch', (tester) async {
    await openTemplates(tester, [testCategory()]);
    await tick(tester, 'tpl:expense:Transportasi/Bensin');
    expect(isTicked(tester, 'tpl:expense:Transportasi'), isTrue);
    await tick(tester, 'tpl:expense:Kesehatan');

    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(categories.calls, ['createMany:3']);
    final drafts = categories.lastCreated;
    expect(drafts.map((d) => d.name), ['Transportasi', 'Kesehatan', 'Bensin']);
    expect(drafts.last.parentId, drafts.first.id);
    expect(drafts.first.id, isNotNull);
    expect(find.widgetWithText(LargeTitleScaffold, 'Kategori'), findsOneWidget);
    expect(find.text('Bensin'), findsOneWidget);
  });

  testWidgets('Tambah writes once', (tester) async {
    await openTemplates(tester, [testCategory()]);
    await tick(tester, 'tpl:expense:Kesehatan');
    categories.hold = Completer<void>();
    await tester.tap(add);
    await tester.tap(add);
    await tester.pump();
    await tester.tap(add);
    expect(categories.calls, ['createMany:1']);
    categories.hold!.complete();
    await tester.pumpAndSettle();
    expect(categories.calls, ['createMany:1']);
  });

  testWidgets('a failure keeps the ticks', (tester) async {
    await openTemplates(tester, [testCategory()]);
    await tick(tester, 'tpl:expense:Kesehatan');
    categories.failNext = const AppFailure('Pesan uji');
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('Pesan uji'), findsOneWidget);
    expect(isTicked(tester, 'tpl:expense:Kesehatan'), isTrue);
    expect(tester.widget<FilledButton>(add).onPressed, isNotNull);
  });

  testWidgets('the back button returns to Kategori', (tester) async {
    await openTemplates(tester, [testCategory()]);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(LargeTitleScaffold, 'Kategori'), findsOneWidget);
    expect(add, findsNothing);
    expect(categories.calls, isEmpty);
  });

  testWidgets('Tambah stays above a 48-dp system bar', (tester) async {
    useBottomInset(tester, 48);
    await openTemplates(tester, [testCategory()]);
    expect(tester.getRect(add).bottom, lessThanOrEqualTo(800 - 48));
  });

  testWidgets('says so when every template exists', (tester) async {
    var next = 0;
    await openTemplates(tester, [
      for (final parent in kCategoryTemplates) ...[
        testCategory(id: parent.name, name: parent.name, type: parent.type),
        for (final child in parent.children)
          testCategory(
            id: 'sub${next++}',
            name: child.name,
            type: child.type,
            parentId: parent.name,
          ),
      ],
    ]);
    expect(find.text('Semua kategori template sudah ada.'), findsOneWidget);
    expect(add, findsNothing);
  });
}
