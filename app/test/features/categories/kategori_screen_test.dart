import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/glass/sheet_page.dart';
import 'package:danasense/core/widgets/solid/grouped_section.dart';
import 'package:danasense/core/widgets/solid/pill_segmented.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

void main() {
  late FakeCategoryRepository categories;

  Future<void> openKategori(
    WidgetTester tester, {
    List<Category>? initial,
    Size size = const Size(400, 800),
  }) async {
    categories = FakeCategoryRepository(
      initial:
          initial ??
          [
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
            testCategory(
              id: 'lm',
              name: 'Lama',
              parentId: 'tr',
              archived: true,
            ),
          ],
    );
    await pumpApp(
      tester,
      wallets: FakeWalletRepository(initial: [testWallet(isPrimary: true)]),
      categories: categories,
      size: size,
    );
    await tester.tap(find.byKey(const ValueKey('tab-Kategori')));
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
    // The disabled item left the menu open.
    expect(find.text('Pindah ke bawah'), findsOneWidget);
    await tester.tapAt(const Offset(10, 790));
    await tester.pumpAndSettle();

    await choose(tester, 'tr', 'Pindah ke bawah');
    expect(categories.calls, isEmpty);
    expect(find.text('Pindah ke atas'), findsOneWidget);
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
    await tester.tap(find.byTooltip('Kategori baru'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SheetPage, 'Kategori baru'), findsOneWidget);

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
    expect(find.widgetWithText(SheetPage, 'Ubah kategori'), findsOneWidget);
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
      await tester.tap(find.byKey(ValueKey('tab-$tab')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Transportasi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.widgetWithText(SheetPage, 'Ubah kategori'), findsOneWidget);
  });

  testWidgets('the type is a pill segmented', (tester) async {
    await openKategori(tester);
    expect(find.byType(PillSegmented<CategoryType>), findsOneWidget);
    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    expect(find.text('Gaji'), findsOneWidget);
    expect(find.text('Transportasi'), findsNothing);
  });

  testWidgets('subs are indented 32 dp under their parent', (tester) async {
    await openKategori(tester);
    double left(String name) => tester.getTopLeft(find.text(name)).dx;
    expect(left('Jajan & kopi') - left('Makan & Minum'), 32);
    // The separator above a row starts under its name.
    expect(
      [
        for (final d in tester.widgetList<Divider>(
          find.descendant(
            of: find.byType(GroupedSection),
            matching: find.byType(Divider),
          ),
        ))
          d.indent,
      ],
      [102, 102, 70],
    );
  });

  testWidgets('the menu is headed by the name, apart from the row button', (
    tester,
  ) async {
    await openKategori(tester);
    expect(
      tester.getSemantics(find.text('Transportasi')),
      isSemantics(label: 'Transportasi', isButton: true),
    );
    await tester.tap(find.byKey(const Key('category-menu-tr')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('glass-menu')),
        matching: find.text('Transportasi'),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.text('Hapus')).style!.color,
      AppColors.light.danger,
    );
  });

  testWidgets('the header fits 360 dp at 200% text', (tester) async {
    useTextScale(tester, 2);
    await openKategori(tester, size: const Size(360, 800));
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Tambah dari template'), findsOneWidget);
    expect(find.byTooltip('Kategori baru'), findsOneWidget);
  });

  testWidgets('the last category scrolls clear of the tab bar with a 48-dp '
      'inset', (tester) async {
    useBottomInset(tester, 48);
    await openKategori(
      tester,
      initial: [
        for (var i = 1; i <= 10; i++)
          testCategory(id: 'c$i', name: 'Kategori $i', sortOrder: i),
      ],
    );
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -3000),
      3000,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Kategori 10')).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const ValueKey('glass-tab-bar'))).top,
      ),
    );
  });

  testWidgets('a long name wraps to two lines on 360 dp', (tester) async {
    await openKategori(
      tester,
      size: const Size(360, 800),
      initial: [testCategory(name: 'Kebutuhan rumah tangga')],
    );
    final name = tester.renderObject<RenderParagraph>(
      find.text('Kebutuhan rumah tangga'),
    );
    expect(name.didExceedMaxLines, isFalse);
    // Two 21-dp lines.
    expect(name.size.height, 42);
  });
}
