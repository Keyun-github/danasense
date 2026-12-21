import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/domain/transaction_draft.dart';
import 'package:danasense/features/transactions/presentation/transaction_form.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final submit = find.widgetWithText(FilledButton, 'Simpan');
  final bca = testWallet(id: 'bca', isPrimary: true, balance: 1250000);
  final gopay = testWallet(id: 'go', name: 'GoPay', balance: 100000);
  final makan = testCategory(id: 'makan', name: 'Makan');
  final kopi = testCategory(id: 'kopi', name: 'Kopi', parentId: 'makan');
  final gaji = testCategory(
    id: 'gaji',
    name: 'Gaji',
    type: CategoryType.income,
  );

  late List<TransactionDraft> saved;
  late List<String> asked;
  setUp(() {
    saved = [];
    asked = [];
  });

  Future<void> pumpForm(
    WidgetTester tester, {
    Transaction? initial,
    List<Wallet>? wallets,
    List<Category>? categories,
    Future<void> Function(TransactionDraft)? onSubmit,
    DateTime? picked,
  }) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: TransactionForm(
              initial: initial,
              wallets: wallets ?? [gopay, bca],
              categories: categories ?? [makan, kopi, gaji],
              now: () => DateTime(2026, 12, 19, 14, 5, 30),
              pickDateTime: (_, _) async => picked,
              onSubmit: onSubmit ?? (draft) async => saved.add(draft),
              onCreateWallet: () => asked.add('dompet'),
              onCreateCategory: (type) => asked.add(type.name),
            ),
          ),
        ),
      ),
    );
  }

  bool enabled(WidgetTester tester) =>
      tester.widget<FilledButton>(submit).onPressed != null;

  Future<void> choose(WidgetTester tester, String key, String option) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pump();
  }

  Finder inside(String key, String text) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

  Future<void> save(WidgetTester tester) async {
    await tester.tap(submit);
    await tester.pumpAndSettle();
  }

  testWidgets('starts as an expense from the primary wallet, now', (
    tester,
  ) async {
    await pumpForm(tester);
    expect(inside('tx-wallet', 'BCA'), findsOneWidget);
    expect(inside('tx-wallet', ' · Rp1.250.000'), findsOneWidget);
    expect(find.text('19 Des 2026, 14.05'), findsOneWidget);
    expect(find.byKey(const Key('line-amount-0')), findsOneWidget);
    expect(find.byKey(const Key('line-amount-1')), findsNothing);
    expect(find.byKey(const Key('line-remove-0')), findsNothing);
    expect(find.text('Pilih kategori untuk setiap baris.'), findsOneWidget);
    expect(enabled(tester), isFalse);
  });

  testWidgets('splits an expense; the total follows the lines', (tester) async {
    await pumpForm(tester);
    await choose(tester, 'line-category-0', 'Makan');
    await enter(tester, 'line-amount-0', '43000');
    await enter(tester, 'line-description-0', 'Makan siang');
    expect(enabled(tester), isTrue);

    await tester.tap(find.text('Tambah baris'));
    await tester.pumpAndSettle();
    expect(enabled(tester), isFalse);
    await choose(tester, 'line-category-1', 'Kopi');
    expect(
      find.text('Isi jumlah setiap baris, lebih dari Rp0.'),
      findsOneWidget,
    );
    await enter(tester, 'line-amount-1', '20000');
    expect(
      tester.widget<Text>(find.byKey(const Key('tx-total'))).data,
      'Rp63.000',
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Toko / penerima (opsional)'),
      'Indomaret',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Catatan (opsional)'),
      'Bareng teman',
    );
    await save(tester);
    expect(
      saved.single,
      TransactionDraft(
        type: TransactionType.expense,
        walletId: 'bca',
        occurredAt: DateTime(2026, 12, 19, 14, 5),
        merchant: 'Indomaret',
        note: 'Bareng teman',
        lines: const [
          LineDraft(
            categoryId: 'makan',
            amount: 43000,
            description: 'Makan siang',
          ),
          LineDraft(categoryId: 'kopi', amount: 20000),
        ],
      ),
    );
  });

  testWidgets('removing a line keeps the others as they are', (tester) async {
    await pumpForm(tester);
    await choose(tester, 'line-category-0', 'Makan');
    await enter(tester, 'line-amount-0', '43000');
    await tester.tap(find.text('Tambah baris'));
    await tester.pumpAndSettle();
    await choose(tester, 'line-category-1', 'Kopi');
    await enter(tester, 'line-amount-1', '20000');
    await enter(tester, 'line-description-1', 'Es kopi');

    await tester.tap(find.byKey(const Key('line-remove-0')));
    await tester.pumpAndSettle();
    expect(inside('line-category-0', 'Kopi'), findsOneWidget);
    expect(inside('line-amount-0', '20.000'), findsOneWidget);
    expect(find.byKey(const Key('line-remove-0')), findsNothing);
    await save(tester);
    expect(saved.single.lines, const [
      LineDraft(categoryId: 'kopi', amount: 20000, description: 'Es kopi'),
    ]);
  });

  testWidgets('the wallet can be changed', (tester) async {
    await pumpForm(tester);
    await choose(tester, 'line-category-0', 'Makan');
    await enter(tester, 'line-amount-0', '5000');
    await choose(tester, 'tx-wallet', 'GoPay');
    await save(tester);
    expect(saved.single.walletId, 'go');
  });

  testWidgets('switching type keeps what was typed', (tester) async {
    await pumpForm(tester);
    await choose(tester, 'line-category-0', 'Kopi');
    await enter(tester, 'line-amount-0', '43000');

    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    expect(inside('line-amount-0', '43.000'), findsOneWidget);
    expect(inside('line-category-0', 'Kopi'), findsNothing);
    expect(enabled(tester), isFalse);

    await tester.tap(find.text('Pengeluaran'));
    await tester.pumpAndSettle();
    expect(inside('line-category-0', 'Kopi'), findsOneWidget);
    expect(enabled(tester), isTrue);
  });

  testWidgets('no income category: offers to create one and keeps the input', (
    tester,
  ) async {
    await pumpForm(tester, categories: [makan]);
    await enter(tester, 'line-amount-0', '5000000');
    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada kategori pemasukan.'), findsOneWidget);
    await tester.tap(find.text('Buat kategori'));
    expect(asked, ['income']);

    await pumpForm(tester, categories: [makan, gaji]);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada kategori pemasukan.'), findsNothing);
    expect(inside('line-amount-0', '5.000.000'), findsOneWidget);
    await choose(tester, 'line-category-0', 'Gaji');
    await save(tester);
    expect(saved.single.type, TransactionType.income);
    expect(saved.single.total, 5000000);
  });

  testWidgets('transfer: never to the wallet it comes from', (tester) async {
    await pumpForm(tester);
    await tester.tap(find.text('Pindah dana'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('line-amount-0')), findsNothing);
    expect(find.text('Pilih dompet tujuan.'), findsOneWidget);

    // Only GoPay can be chosen: BCA is the source.
    await tester.tap(find.byKey(const Key('tx-to-wallet')));
    await tester.pumpAndSettle();
    expect(find.text('BCA'), findsOneWidget);
    await tester.tap(find.text('GoPay').last);
    await tester.pumpAndSettle();
    await enter(tester, 'tx-transfer-amount', '50000');
    expect(enabled(tester), isTrue);

    await choose(tester, 'tx-wallet', 'GoPay');
    expect(inside('tx-to-wallet', 'GoPay'), findsNothing);
    expect(find.text('Pilih dompet tujuan.'), findsOneWidget);
    expect(enabled(tester), isFalse);

    await choose(tester, 'tx-to-wallet', 'BCA');
    await save(tester);
    final draft = saved.single;
    expect(
      (draft.type, draft.walletId, draft.toWalletId, draft.total),
      (TransactionType.transfer, 'go', 'bca', 50000),
    );
  });

  testWidgets('transfer with one wallet: offers to create another', (
    tester,
  ) async {
    await pumpForm(tester, wallets: [bca]);
    await tester.tap(find.text('Pindah dana'));
    await tester.pumpAndSettle();
    expect(
      find.text('Pindah dana butuh minimal dua dompet aktif.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Buat dompet'));
    expect(asked, ['dompet']);
    expect(enabled(tester), isFalse);
  });

  testWidgets('says when the balance will not change', (tester) async {
    final opening = DateTime(2026, 12, 19, 10);
    await pumpForm(
      tester,
      wallets: [
        bca.copyWith(openingBalanceAt: opening),
        gopay.copyWith(openingBalanceAt: opening),
      ],
      picked: DateTime(2026, 12, 18, 9),
    );
    expect(find.textContaining('tidak berubah'), findsNothing);

    await tester.tap(find.byKey(const Key('tx-date')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Waktu ini sebelum saldo awal BCA. Transaksi tetap dicatat, '
        'tetapi saldo BCA tidak berubah.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Pindah dana'));
    await tester.pumpAndSettle();
    await choose(tester, 'tx-to-wallet', 'GoPay');
    expect(
      find.textContaining('tetapi saldo BCA dan GoPay tidak berubah.'),
      findsOneWidget,
    );
  });

  testWidgets('editing prefills, archived choices included', (tester) async {
    final old = testWallet(id: 'old', name: 'Lama', archived: true);
    final rokok = testCategory(id: 'rokok', name: 'Rokok', archived: true);
    final initial = testTransaction(
      walletId: 'old',
      occurredAt: DateTime.utc(2026, 12, 18, 3),
      merchantOrParty: 'Warung',
      note: 'Catatan lama',
      lines: [
        testLine(categoryId: 'rokok', description: 'Sebungkus', amount: 30000),
        testLine(id: 'l2', categoryId: 'kopi', amount: 5000, sortOrder: 1),
      ],
    );
    await pumpForm(
      tester,
      initial: initial,
      wallets: [bca, gopay, old],
      categories: [makan, kopi, gaji, rokok],
    );

    expect(find.byType(SegmentedButton<TransactionType>), findsNothing);
    expect(inside('tx-wallet', 'Lama (diarsipkan)'), findsOneWidget);
    expect(inside('line-category-0', 'Rokok (diarsipkan)'), findsOneWidget);
    expect(inside('line-amount-1', '5.000'), findsOneWidget);
    await save(tester);
    expect(
      saved.single,
      TransactionDraft(
        type: TransactionType.expense,
        walletId: 'old',
        occurredAt: initial.occurredAt,
        merchant: 'Warung',
        note: 'Catatan lama',
        lines: const [
          LineDraft(
            categoryId: 'rokok',
            amount: 30000,
            description: 'Sebungkus',
          ),
          LineDraft(categoryId: 'kopi', amount: 5000),
        ],
      ),
    );
  });

  testWidgets('editing a transfer prefills both wallets', (tester) async {
    await pumpForm(
      tester,
      initial: testTransaction(
        type: TransactionType.transfer,
        walletId: 'go',
        toWalletId: 'bca',
        transferAmount: 75000,
      ),
    );
    expect(inside('tx-wallet', 'GoPay'), findsOneWidget);
    expect(inside('tx-to-wallet', 'BCA'), findsOneWidget);
    expect(inside('tx-transfer-amount', '75.000'), findsOneWidget);
    expect(enabled(tester), isTrue);
  });

  testWidgets('a double tap saves once', (tester) async {
    final hold = Completer<void>();
    var calls = 0;
    await pumpForm(
      tester,
      onSubmit: (_) {
        calls++;
        return hold.future;
      },
    );
    await choose(tester, 'line-category-0', 'Makan');
    await enter(tester, 'line-amount-0', '5000');
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(calls, 1);
    expect(enabled(tester), isFalse);
    hold.complete();
    await tester.pumpAndSettle();
    expect(enabled(tester), isFalse);
  });

  testWidgets('a rejected save says why, keeps the input, can be retried', (
    tester,
  ) async {
    await pumpForm(
      tester,
      onSubmit: (_) async => throw const AppFailure('Pesan uji'),
    );
    await choose(tester, 'line-category-0', 'Makan');
    await enter(tester, 'line-amount-0', '5000');
    await save(tester);
    expect(find.text('Pesan uji'), findsOneWidget);
    expect(inside('line-amount-0', '5.000'), findsOneWidget);
    expect(enabled(tester), isTrue);
  });
}
