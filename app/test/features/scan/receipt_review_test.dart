import 'dart:async';

import 'package:danasense/core/dates.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/core/widgets/warning_note.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/scan/domain/receipt_draft.dart';
import 'package:danasense/features/scan/presentation/receipt_review.dart';
import 'package:danasense/features/transactions/presentation/form_parts.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_photo_source.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/real_font.dart';
import '../../helpers/receipts.dart';
import '../../helpers/sheet_error.dart';
import '../../helpers/theme_harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final save = find.widgetWithText(FilledButton, 'Simpan');
  final done = find.widgetWithText(FilledButton, 'Selesai');
  final makan = testCategory(id: 'makan', name: 'Makan');
  final kopi = testCategory(id: 'kopi', name: 'Kopi', parentId: 'makan');
  final rumah = testCategory(id: 'rumah', name: 'Kebutuhan rumah');
  final gaji = testCategory(
    id: 'gaji',
    name: 'Gaji',
    type: CategoryType.income,
  );

  late List<ReceiptDraft> saved;
  setUp(() => saved = []);

  Future<void> pumpReview(
    WidgetTester tester, {
    ReceiptDraft? receipt,
    List<Wallet>? wallets,
    Future<void> Function(ReceiptDraft)? onSubmit,
    DateTime? picked,
    Size size = const Size(400, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        home: ReceiptReview(
          initial: receipt ?? testReceipt(),
          photo: testPhoto,
          wallets:
              wallets ??
              [
                testWallet(isPrimary: true, balance: 1200000),
                testWallet(id: 'go', name: 'GoPay', balance: 50000),
              ],
          categories: [makan, kopi, rumah, gaji],
          now: () => DateTime(2026, 12, 23, 14, 5, 30),
          pickDateTime: (_, _) async => picked,
          onSubmit: onSubmit ?? (receipt) async => saved.add(receipt),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder row(int key) => find.byKey(Key('item-$key'));
  Finder inRow(int key, String text) =>
      find.descendant(of: row(key), matching: find.text(text));

  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(save).onPressed != null;

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> categoryForAll(WidgetTester tester, String name) async {
    await tapText(tester, 'Kategori untuk semua barang');
    await tapText(tester, name);
  }

  Future<void> openItem(WidgetTester tester, int key) async {
    await tester.tap(row(key));
    await tester.pumpAndSettle();
  }

  Future<void> cancelSheet(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();
  }

  Future<void> finishSheet(WidgetTester tester) async {
    await tester.tap(done);
    await tester.pumpAndSettle();
  }

  testWidgets('the receipt drawn in the spec', (tester) async {
    await pumpReview(tester);
    expect(find.text('Periksa struk'), findsOneWidget);
    expect(find.text('Rp92.900', findRichText: true), findsOneWidget);
    expect(find.text('Barang + pajak Rp92.000, kurang Rp900'), findsOneWidget);
    expect(find.text('Pakai total Rp92.900'), findsOneWidget);
    expect(find.text('Warung Sari'), findsOneWidget);
    expect(
      find.text(formatDateTime(DateTime.parse('2026-12-23T12:40:00+07:00'))),
      findsOneWidget,
    );
    expect(find.text(' · Rp1.200.000'), findsOneWidget);
    expect(find.text('Barang (2)'), findsOneWidget);
    expect(inRow(0, 'Nasi ayam'), findsOneWidget);
    expect(inRow(0, '2 × 25.000'), findsOneWidget);
    expect(inRow(0, 'Rp50.000'), findsOneWidget);
    expect(inRow(1, 'Shampo'), findsOneWidget);
    expect(inRow(1, 'Rp32.000'), findsOneWidget);
    expect(find.text('Belum ada kategori'), findsNWidgets(2));
    expect(find.text('Pajak'), findsOneWidget);
    expect(find.text('Rp10.000'), findsOneWidget);
    expect(find.text('Service'), findsNothing);
    expect(find.byType(WarningNote), findsNothing);
    expect(canSave(tester), isFalse);
  });

  testWidgets('"Pakai total" counts for one difference only', (tester) async {
    await pumpReview(tester);
    await tapText(tester, 'Pakai total Rp92.900');
    expect(find.text('Selisih Rp900 dibagi ke tiap barang'), findsOneWidget);
    // What still locks "Simpan" is said right below it.
    expect(find.text('2 barang belum punya kategori'), findsOneWidget);

    await tapText(tester, 'Batalkan');
    expect(find.text('Pakai total Rp92.900'), findsOneWidget);
    await tapText(tester, 'Pakai total Rp92.900');

    await openItem(tester, 1);
    await tester.enterText(find.byKey(const Key('item-price')), '30000');
    await finishSheet(tester);
    expect(
      find.text('Barang + pajak Rp90.000, kurang Rp2.900'),
      findsOneWidget,
    );
    expect(find.text('Pakai total Rp92.900'), findsOneWidget);
  });

  testWidgets('correcting the total makes it match', (tester) async {
    await pumpReview(tester);
    await tester.tap(find.byKey(const Key('receipt-total')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('total-field')), '92000');
    await finishSheet(tester);
    expect(find.text('Cocok dengan struk'), findsOneWidget);
    expect(find.textContaining('Pakai total'), findsNothing);
  });

  testWidgets('a receipt without a total', (tester) async {
    await pumpReview(
      tester,
      receipt: testReceipt(scan: warungSari(draft: {'total': null})),
    );
    expect(find.text('Isi total yang kamu bayar.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('receipt-total')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(done).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('total-field')), '0');
    await tester.pump();
    expect(tester.widget<FilledButton>(done).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('total-field')), '92000');
    await tester.pump();
    await finishSheet(tester);
    expect(find.text('Cocok dengan struk'), findsOneWidget);
  });

  testWidgets('one category for every item', (tester) async {
    await pumpReview(tester);
    await tapText(tester, 'Pakai total Rp92.900');
    await tapText(tester, 'Kategori untuk semua barang');
    expect(find.text('Gaji'), findsNothing, reason: 'an income category');
    await tapText(tester, 'Makan');
    expect(inRow(0, 'Makan'), findsOneWidget);
    expect(inRow(1, 'Makan'), findsOneWidget);
    expect(canSave(tester), isTrue);
  });

  testWidgets('a category for the chosen items', (tester) async {
    await pumpReview(tester);
    await categoryForAll(tester, 'Makan');
    await tester.tap(find.byKey(const Key('item-pick-1')));
    await tester.pumpAndSettle();
    expect(find.text('1 barang dipilih'), findsOneWidget);
    expect(find.text('Kategori untuk semua barang'), findsNothing);

    await tapText(tester, 'Pilih kategori');
    await tapText(tester, 'Kebutuhan rumah');
    expect(inRow(0, 'Makan'), findsOneWidget);
    expect(inRow(1, 'Kebutuhan rumah'), findsOneWidget);
    expect(find.text('Kategori untuk semua barang'), findsOneWidget);
  });

  testWidgets('a second tap on the circle takes the item out again', (
    tester,
  ) async {
    await pumpReview(tester);
    for (final chosen in [true, false]) {
      await tester.tap(find.byKey(const Key('item-pick-0')));
      await tester.pumpAndSettle();
      expect(
        find.text('1 barang dipilih'),
        chosen ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('a new item is not chosen because a deleted one was', (
    tester,
  ) async {
    await pumpReview(tester);
    await tester.tap(find.byKey(const Key('item-pick-1')));
    await tester.pumpAndSettle();
    await openItem(tester, 1);
    await tapText(tester, 'Hapus barang');
    await tapText(tester, 'Tambah barang');
    await tester.enterText(find.byKey(const Key('item-name')), 'Teh');
    await tester.enterText(find.byKey(const Key('item-price')), '5000');
    await finishSheet(tester);
    expect(find.text('Teh'), findsOneWidget);
    expect(find.text('Kategori untuk semua barang'), findsOneWidget);
  });

  testWidgets('a name that the keyboard still corrects is not lost', (
    tester,
  ) async {
    await pumpReview(tester);
    final merchant = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Warung Sari'),
    );
    await tapText(tester, 'Kategori untuk semua barang');
    // iOS corrects the last word when the field loses the focus.
    merchant.onChanged!('Warung Sri');
    await tapText(tester, 'Makan');
    await tapText(tester, 'Pakai total Rp92.900');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved.single.merchant, 'Warung Sri');
  });

  testWidgets('an item changes, stays or goes', (tester) async {
    await pumpReview(tester);
    await openItem(tester, 0);
    expect(find.text('Ubah barang'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('item-name')), 'Nasi bebek');
    await tester.enterText(find.byKey(const Key('item-quantity')), '3');
    await tester.enterText(find.byKey(const Key('item-price')), '75000');
    await tester.tap(find.byKey(const Key('item-category')));
    await tester.pumpAndSettle();
    await tapText(tester, 'Kopi');
    await finishSheet(tester);
    expect(inRow(0, 'Nasi bebek'), findsOneWidget);
    expect(inRow(0, '3 × 25.000'), findsOneWidget);
    expect(inRow(0, 'Rp75.000'), findsOneWidget);
    expect(inRow(0, 'Kopi'), findsOneWidget);

    await openItem(tester, 0);
    await tester.enterText(find.byKey(const Key('item-name')), 'Salah');
    await cancelSheet(tester);
    expect(inRow(0, 'Nasi bebek'), findsOneWidget);

    // A chosen item that is removed is no longer chosen.
    await tester.tap(find.byKey(const Key('item-pick-0')));
    await tester.pumpAndSettle();
    await openItem(tester, 0);
    await tapText(tester, 'Hapus barang');
    expect(row(0), findsNothing);
    expect(find.text('Barang (1)'), findsOneWidget);
    expect(find.text('Kategori untuk semua barang'), findsOneWidget);
  });

  testWidgets('an emptied price is Rp0 and needs no category', (tester) async {
    await pumpReview(tester);
    await openItem(tester, 1);
    await tester.enterText(find.byKey(const Key('item-price')), '');
    await tester.pump();
    await finishSheet(tester);
    expect(inRow(1, 'Rp0'), findsOneWidget);
    expect(inRow(1, 'Belum ada kategori'), findsNothing);
    expect(find.byKey(const Key('item-pick-1')), findsNothing);
    expect(inRow(0, 'Belum ada kategori'), findsOneWidget);
  });

  testWidgets('a new item goes last', (tester) async {
    await pumpReview(tester);
    await tapText(tester, 'Tambah barang');
    expect(find.text('Hapus barang'), findsNothing);
    expect(tester.widget<FilledButton>(done).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('item-name')), 'Es teh');
    await tester.enterText(find.byKey(const Key('item-price')), '900');
    await tester.pump();
    await finishSheet(tester);
    expect(find.text('Barang (3)'), findsOneWidget);
    expect(inRow(2, 'Es teh'), findsOneWidget);
    expect(
      tester.getTopLeft(row(2)).dy,
      greaterThan(tester.getTopLeft(row(1)).dy),
    );
    expect(find.text('Cocok dengan struk'), findsOneWidget);
  });

  testWidgets('tax and discount: only what is there', (tester) async {
    await pumpReview(
      tester,
      receipt: testReceipt(scan: warungSari(draft: {'tax': 0})),
    );
    expect(find.text('Barang Rp82.000, kurang Rp10.900'), findsOneWidget);
    await tapText(tester, 'Pajak & diskon: tidak ada');
    await tester.enterText(find.byKey(const Key('extra-discount')), '5000');
    await finishSheet(tester);
    expect(find.text('Diskon'), findsOneWidget);
    expect(find.text('-Rp5.000'), findsOneWidget);
    expect(find.text('Pajak'), findsNothing);
    expect(find.text('Pembulatan'), findsNothing);

    await tapText(tester, 'Diskon');
    await tester.enterText(find.byKey(const Key('extra-rounding')), '50');
    await tester.tap(find.byKey(const Key('minus')));
    await tester.pump();
    await finishSheet(tester);
    expect(find.text('Diskon'), findsOneWidget);
    expect(find.text('Pembulatan'), findsOneWidget);
    expect(find.text('-Rp50'), findsOneWidget);

    await tapText(tester, 'Pembulatan');
    await tester.enterText(find.byKey(const Key('extra-discount')), '');
    await cancelSheet(tester);
    expect(find.text('-Rp5.000'), findsOneWidget);
  });

  group('marks', () {
    const texts = [
      'Periksa total. AI kurang yakin.',
      'Periksa tanggal. AI kurang yakin.',
      'Periksa daftar barang. AI kurang yakin.',
      'Jumlah × harga tidak cocok.',
    ];

    Future<void> pumpDoubtful(WidgetTester tester) => pumpReview(
      tester,
      receipt: testReceipt(
        scan: warungSari(
          warnings: [
            'LOW_CONFIDENCE:total',
            'LOW_CONFIDENCE:occurred_at',
            'LOW_CONFIDENCE:items',
            'ITEM_MISMATCH:1',
          ],
        ),
      ),
    );

    List<String> shown(WidgetTester tester) => [
      for (final note in tester.widgetList<WarningNote>(
        find.byType(WarningNote),
      ))
        note.text,
    ];

    testWidgets('go away one by one, also after a cancel', (tester) async {
      await pumpDoubtful(tester);
      expect(shown(tester), texts);
      expect(
        find.descendant(of: row(1), matching: find.text(texts[3])),
        findsOneWidget,
      );

      // The picker is cancelled here.
      await tester.tap(find.byKey(const Key('receipt-date')));
      await tester.pumpAndSettle();
      expect(shown(tester), [texts[0], texts[2], texts[3]]);

      await tester.tap(find.byKey(const Key('receipt-total')));
      await tester.pumpAndSettle();
      await cancelSheet(tester);
      expect(shown(tester), [texts[2], texts[3]]);

      // Opening another item also counts as looking at the list.
      await openItem(tester, 0);
      await cancelSheet(tester);
      expect(shown(tester), [texts[3]]);

      await openItem(tester, 1);
      await finishSheet(tester);
      expect(shown(tester), isEmpty);
    });

    testWidgets('never lock "Simpan"', (tester) async {
      await pumpDoubtful(tester);
      await tapText(tester, 'Pakai total Rp92.900');
      await categoryForAll(tester, 'Makan');
      expect(shown(tester), texts);
      expect(canSave(tester), isTrue);
    });

    testWidgets('a receipt that may be recorded already', (tester) async {
      await pumpReview(
        tester,
        receipt: testReceipt(
          scan: warungSari(
            draft: {'total': 92000},
            warnings: ['POSSIBLE_DUPLICATE'],
          ),
        ),
      );
      expect(shown(tester), ['Struk ini mungkin sudah dicatat.']);
      await categoryForAll(tester, 'Makan');
      expect(canSave(tester), isTrue);
    });
  });

  testWidgets('a date before the opening balance of the chosen wallet', (
    tester,
  ) async {
    await pumpReview(
      tester,
      wallets: [
        testWallet(isPrimary: true),
        testWallet(
          id: 'go',
          name: 'GoPay',
          openingBalanceAt: DateTime(2026, 12, 24),
        ),
      ],
    );
    final notice = find.textContaining('Waktu ini sebelum saldo awal');
    expect(notice, findsNothing);
    await tester.tap(find.byKey(const Key('receipt-wallet')));
    await tester.pumpAndSettle();
    await tapText(tester, 'GoPay');
    expect(notice, findsOneWidget);
    expect(
      find.descendant(of: find.byType(BalanceNotice), matching: notice),
      findsOneWidget,
    );
  });

  testWidgets('the keyboard never replaces a typed store name', (tester) async {
    await pumpReview(tester);
    await tester.showKeyboard(
      find.widgetWithText(TextField, 'Toko / penerima (opsional)'),
    );
    final keyboard = tester.testTextInput.setClientArgs!;
    expect(keyboard['autocorrect'], isFalse);
    expect(keyboard['enableSuggestions'], isFalse);
  });

  testWidgets('another date', (tester) async {
    final picked = DateTime(2026, 12, 20, 9, 15);
    await pumpReview(tester, picked: picked);
    await tester.tap(find.byKey(const Key('receipt-date')));
    await tester.pumpAndSettle();
    expect(find.text(formatDateTime(picked)), findsOneWidget);
  });

  testWidgets('the photo opens, zooms and closes', (tester) async {
    await pumpReview(tester);
    await tapText(tester, 'Lihat foto struk');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.bySemanticsLabel('Foto struk'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.text('Periksa struk'), findsOneWidget);
  });

  group('saving', () {
    Future<void> pumpReady(
      WidgetTester tester, {
      Future<void> Function(ReceiptDraft)? onSubmit,
      Size size = const Size(400, 1600),
    }) async {
      await pumpReview(tester, onSubmit: onSubmit, size: size);
      await tapText(tester, 'Pakai total Rp92.900');
      await categoryForAll(tester, 'Makan');
    }

    testWidgets('two quick taps send what is on screen once', (tester) async {
      final reply = Completer<void>();
      await pumpReady(
        tester,
        onSubmit: (receipt) {
          saved.add(receipt);
          return reply.future;
        },
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Toko / penerima (opsional)'),
        'Warung Sari 2',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Catatan (opsional)'),
        'makan siang',
      );
      await tester.pump();
      await tester.tap(save);
      await tester.tap(save);
      await tester.pump();
      expect(canSave(tester), isFalse);

      // Nothing can be changed while it is being saved.
      await tester.tap(row(0), warnIfMissed: false);
      await tester.tap(
        find.text('Kategori untuk semua barang'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Ubah barang'), findsNothing);
      expect(find.text('Kebutuhan rumah'), findsNothing);

      reply.complete();
      await tester.pumpAndSettle();
      expect(canSave(tester), isFalse, reason: 'its screen is closing');
      final receipt = saved.single;
      expect(receipt.problem, isNull);
      expect(receipt.merchant, 'Warung Sari 2');
      expect(receipt.note, 'makan siang');
      expect(receipt.walletId, 'w1');
      expect(receipt.items.map((item) => item.categoryId), ['makan', 'makan']);
      expect(receipt.toTransaction().total, 92900);
    });

    testWidgets('a rejected save keeps every correction', (tester) async {
      var fail = true;
      await pumpReady(
        tester,
        size: const Size(400, 640),
        onSubmit: (receipt) async {
          saved.add(receipt);
          if (fail) throw const AppFailure('Tidak ada koneksi internet.');
        },
      );
      await scrollSheetToEnd(tester);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
      expectErrorShown(tester, 'receipt-error');
      expect(find.text('Selisih Rp900 dibagi ke tiap barang'), findsOneWidget);
      expect(canSave(tester), isTrue);

      fail = false;
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('receipt-error')), findsNothing);
      expect(saved, hasLength(2));
      expect(saved.first, saved.last);
    });
  });

  group('on every screen', () {
    /// Texts with an amount are on screen in full: no ellipsis.
    void expectWholeAmounts(WidgetTester tester) {
      final amounts = find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains(RegExp(r'\d')),
      );
      expect(amounts, findsWidgets);
      for (final element in amounts.evaluate()) {
        final text = element.renderObject! as RenderParagraph;
        expect(
          text.didExceedMaxLines,
          isFalse,
          reason: text.text.toPlainText(),
        );
      }
    }

    final huge = testReceipt(
      scan: warungSari(
        draft: {
          'merchant_or_party': 'Supermarket Sumber Rejeki Makmur Abadi Jaya',
          'items': [
            {
              'name': 'Minyak goreng kemasan ulang dua liter',
              'qty': 0.375,
              'unit_price': 800000000000000,
              'amount': 300000000000000,
            },
            {
              'name': 'INDOMIEGORENGSPESIALJUMBO',
              'qty': 1,
              'unit_price': null,
              'amount': -100000000000000,
            },
            {'name': 'Kantong', 'qty': 1, 'unit_price': 0, 'amount': 0},
          ],
          'tax': 100000000000000,
          'service_charge': 100000000000000,
          'discount': 100000000000000,
          'rounding': -100000000000000,
          'total': 999999999999999,
        },
        warnings: [
          'LOW_CONFIDENCE:total',
          'LOW_CONFIDENCE:occurred_at',
          'LOW_CONFIDENCE:items',
          'ITEM_MISMATCH:0',
          'POSSIBLE_DUPLICATE',
        ],
      ),
    );

    for (final scale in [1.0, 2.0]) {
      testWidgets('320 px wide, text × $scale, 15 digits', (tester) async {
        useTextScale(tester, scale);
        await pumpReview(tester, receipt: huge, size: const Size(320, 6000));
        expect(find.text('Rp300.000.000.000.000'), findsOneWidget);
        expectWholeAmounts(tester);

        await tester.tap(find.byKey(const Key('item-pick-0')));
        await tester.pumpAndSettle();
        expectWholeAmounts(tester);
        await tester.tap(find.textContaining('Pakai total'));
        await tester.pumpAndSettle();
        expectWholeAmounts(tester);

        await openItem(tester, 0);
        await cancelSheet(tester);
        await tapText(tester, 'Pajak');
        await cancelSheet(tester);
        await tester.tap(find.byKey(const Key('receipt-total')));
        await tester.pumpAndSettle();
        await cancelSheet(tester);
      });
    }

    testWidgets('large text breaks no word inside', (tester) async {
      useTextScale(tester, 2);
      await pumpReview(
        tester,
        size: const Size(360, 3000),
        receipt: testReceipt(
          scan: warungSari(
            draft: {
              'items': [
                {'name': 'Es', 'qty': 2, 'unit_price': 25000, 'amount': 50000},
              ],
            },
          ),
        ),
      );
      for (final text in ['Es', '2 × 25.000', 'Belum ada kategori']) {
        expectWholeWords(tester, text);
      }
      expectWholeAmounts(tester);
    });

    testWidgets('dark, and with high contrast', (tester) async {
      useDarkMode(tester);
      useHighContrast(tester);
      await pumpReview(tester, receipt: huge, size: const Size(400, 2400));
      expect(
        find.descendant(
          of: find.byType(WarningNote),
          matching: find.byIcon(Icons.warning_amber_rounded),
        ),
        findsNWidgets(5),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('60 items: the category bar stays', (tester) async {
      await pumpReview(
        tester,
        size: const Size(400, 800),
        receipt: testReceipt(
          scan: warungSari(
            draft: {
              'items': [
                for (var i = 0; i < 60; i++)
                  {
                    'name': 'Barang $i',
                    'qty': 1,
                    'unit_price': null,
                    'amount': 1000,
                  },
              ],
            },
          ),
        ),
      );
      final bar = find.text('Kategori untuk semua barang');
      final before = tester.getRect(bar);
      await tester.ensureVisible(row(59));
      await tester.pumpAndSettle();
      expect(tester.getRect(bar), before);
      expect(tester.getRect(row(59)).bottom, lessThan(before.top));
      await openItem(tester, 59);
      expect(find.text('Ubah barang'), findsOneWidget);
    });

    testWidgets('nothing hides behind the phone\'s own buttons', (
      tester,
    ) async {
      useBottomInset(tester, 48);
      await pumpReview(tester, size: const Size(400, 800));
      expect(
        tester
            .getRect(
              find.widgetWithText(FilledButton, 'Kategori untuk semua barang'),
            )
            .bottom,
        lessThanOrEqualTo(800 - 48),
      );
    });
  });

  testWidgets('for a screen reader', (tester) async {
    await pumpReview(tester);
    expect(
      tester.getSemantics(find.byKey(const Key('receipt-status'))),
      isSemantics(isLiveRegion: true),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('receipt-total'))),
      isSemantics(isButton: true, label: 'Total', value: 'Rp92.900'),
    );
    final circle = find.byKey(const Key('item-pick-0'));
    expect(
      tester.getSemantics(circle),
      isSemantics(
        label: 'Pilih Nasi ayam',
        hasCheckedState: true,
        isChecked: false,
        hasTapAction: true,
      ),
    );
    expect(tester.getSize(circle).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(circle).height, greaterThanOrEqualTo(48));
    await tester.tap(circle);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(circle), isSemantics(isChecked: true));
    expect(
      tester.getSemantics(row(0)),
      isSemantics(isButton: true, hasTapAction: true),
    );
  });
}
