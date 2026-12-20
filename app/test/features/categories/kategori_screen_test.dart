import 'package:danasense/core/errors.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';

void main() {
  late FakeCategoryRepository categories;

  Future<void> openKategori(WidgetTester tester) async {
    categories = FakeCategoryRepository(
      initial: [
        testCategory(id: 'mm'),
        testCategory(id: 'jk', name: 'Jajan & kopi', parentId: 'mm'),
        testCategory(
          id: 'ml',
          name: 'Makan di luar',
          parentId: 'mm',
          sortOrder: 1,
        ),
        testCategory(id: 'tr', name: 'Transportasi', sortOrder: 1),
        testCategory(id: 'gj', name: 'Gaji', type: CategoryType.income),
        testCategory(id: 'lm', name: 'Lama', parentId: 'tr', archived: true),
      ],
    );
    await pumpApp(
      tester,
      wallets: FakeWalletRepository(initial: [testWallet(isPrimary: true)]),
      categories: categories,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Kategori'),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String id, String action) async {
    final menu = find.byKey(Key('category-menu-$id'));
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String name) =>
      tester.getTopLeft(find.text(name)).dy;

  testWidgets('shows the tree per type, archive folded', (tester) async {
    await openKategori(tester);
    final tops = [
      for (final name in [
        'Makan & Minum',
        'Jajan & kopi',
        'Makan di luar',
        'Transportasi',
      ])
        top(tester, name),
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('Gaji'), findsNothing);
    expect(find.text('Lama'), findsNothing);

    await tester.tap(find.text('Diarsipkan (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Lama'), findsOneWidget);
    expect(find.text('Sub dari Transportasi'), findsOneWidget);

    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    expect(find.text('Gaji'), findsOneWidget);
    expect(find.text('Transportasi'), findsNothing);
  });

  testWidgets('moving a parent down swaps it with the next', (tester) async {
    await openKategori(tester);
    await choose(tester, 'mm', 'Pindah ke bawah');
    expect(categories.lastReorder, {'tr': 0, 'mm': 1});
    expect(top(tester, 'Transportasi'), lessThan(top(tester, 'Makan & Minum')));
  });

  testWidgets('the first and last cannot move past the end', (tester) async {
    await openKategori(tester);
    await choose(tester, 'mm', 'Pindah ke atas');
    expect(categories.calls, isEmpty);
  });

  testWidgets('a rejected archive explains why', (tester) async {
    const message =
        'Kategori pengeluaran terakhir tidak bisa diarsipkan atau dihapus. '
        'Buat kategori pengeluaran lain dulu.';
    await openKategori(tester);
    categories.failNext = const AppFailure(message, code: 'DS201');
    await choose(tester, 'tr', 'Arsipkan');
    expect(find.widgetWithText(SnackBar, message), findsOneWidget);
  });

  testWidgets('deleting a used category offers to archive it', (tester) async {
    await openKategori(tester);
    categories.failNext = const AppFailure('dipakai', code: '23503');
    await choose(tester, 'tr', 'Hapus');
    expect(find.text('Kategori "Transportasi" akan dihapus.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(
      find.text('Kategori ini sudah dipakai. Arsipkan saja?'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Arsipkan'));
    await tester.pumpAndSettle();
    expect(categories.calls, ['delete:tr', 'setArchived:tr:true']);
  });

  testWidgets('a sub cannot be restored under an archived parent', (
    tester,
  ) async {
    await openKategori(tester);
    await tester.tap(find.text('Diarsipkan (1)'));
    await tester.pumpAndSettle();
    categories.failNext = const AppFailure(
      'Pulihkan kategori induknya dulu.',
      code: 'DS204',
    );
    await choose(tester, 'lm', 'Pulihkan');
    expect(find.text('Pulihkan kategori induknya dulu.'), findsOneWidget);
  });

  testWidgets('a new category takes the type of the open tab', (tester) async {
    await openKategori(tester);
    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kategori baru'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Kategori baru'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nama kategori'),
      'Bonus',
    );
    await tester.pump();
    final save = find.widgetWithText(FilledButton, 'Simpan');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final draft = categories.lastCreated.single;
    expect(draft.type, CategoryType.income);
    expect(draft.parentId, isNull);
    expect(draft.sortOrder, 1);
    expect(find.text('Bonus'), findsOneWidget);
  });

  Future<void> edit(
    WidgetTester tester,
    String name, {
    String? newParent,
  }) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Ubah kategori'), findsOneWidget);
    if (newParent != null) {
      await tester.tap(find.byKey(const Key('category-parent')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(newParent).last);
      await tester.pumpAndSettle();
    }
    final save = find.widgetWithText(FilledButton, 'Simpan');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
  }

  testWidgets('editing keeps the place among siblings', (tester) async {
    await openKategori(tester);
    await edit(tester, 'Makan di luar');
    expect(categories.lastUpdate!.parentId, 'mm');
    expect(categories.lastUpdate!.sortOrder, 1);
  });

  testWidgets('moving to another parent goes to its end', (tester) async {
    await openKategori(tester);
    await edit(tester, 'Makan di luar', newParent: 'Transportasi');
    expect(categories.lastUpdate!.parentId, 'tr');
    expect(categories.lastUpdate!.sortOrder, 1);
  });

  testWidgets('a parent with subs cannot get a parent', (tester) async {
    await openKategori(tester);
    await tester.tap(find.text('Makan & Minum'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-parent')), findsNothing);
  });

  testWidgets('a form opens after both Dompet and Kategori were visited', (
    tester,
  ) async {
    await openKategori(tester);
    for (final tab in ['Dompet', 'Kategori']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Transportasi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.widgetWithText(AppBar, 'Ubah kategori'), findsOneWidget);
  });
}
