import 'dart:async';

import 'package:danasense/core/dates.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/core/widgets/warning_note.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/scan/domain/proof_draft.dart';
import 'package:danasense/features/scan/presentation/proof_review.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/presentation/form_parts.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_photo_source.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/proofs.dart';
import '../../helpers/real_font.dart';
import '../../helpers/sheet_error.dart';
import '../../helpers/theme_harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final save = find.widgetWithText(FilledButton, 'Simpan');
  final done = find.widgetWithText(FilledButton, 'Selesai');
  final bca = testWallet(isPrimary: true, balance: 1200000);
  final gopay = testWallet(id: 'go', name: 'GoPay', balance: 50000);
  final categories = [
    ...proofCategories,
    testCategory(id: 'gaji', name: 'Gaji', type: CategoryType.income),
    testCategory(id: 'lama', name: 'Lama', archived: true),
  ];

  late List<ProofDraft> saved;
  late int walletsAsked;
  setUp(() {
    saved = [];
    walletsAsked = 0;
  });

  Future<void> pumpReview(
    WidgetTester tester, {
    ProofDraft? proof,
    List<Wallet>? wallets,
    Future<void> Function(ProofDraft)? onSubmit,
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
        home: ProofReview(
          initial: proof ?? testProof(),
          photo: testPhoto,
          wallets: wallets ?? [bca, gopay],
          categories: categories,
          now: () => DateTime(2026, 12, 23, 14, 5, 30),
          pickDateTime: (_, _) async => picked,
          onCreateWallet: () => walletsAsked++,
          onSubmit: onSubmit ?? (proof) async => saved.add(proof),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(save).onPressed != null;

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String key, String name) async {
    await tapKey(tester, key);
    await tapText(tester, name);
  }

  Future<void> fill(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pump();
  }

  Future<void> finishSheet(WidgetTester tester) async {
    await tester.tap(done);
    await tester.pumpAndSettle();
  }

  Future<void> cancelSheet(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();
  }

  Finder inKey(String key, String text) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

  List<String> marks(WidgetTester tester) => [
    for (final note in tester.widgetList<WarningNote>(find.byType(WarningNote)))
      note.text,
  ];

  group('the rows (spec §7.2)', () {
    void expectShown(List<String> texts, List<String> missing) {
      for (final text in texts) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      for (final text in missing) {
        expect(find.text(text), findsNothing, reason: text);
      }
    }

    testWidgets('a BCA expense', (tester) async {
      await pumpReview(tester);
      expect(find.text('Rp250.000', findRichText: true), findsOneWidget);
      expectShown(
        [
          'Periksa bukti',
          'Lihat foto bukti',
          'Pengeluaran',
          'Pindah dana',
          'Penerima',
          'Budi Santoso',
          'Rekening',
          'BCA ••••1234',
          'Tanggal',
          formatDateTime(DateTime.parse('2026-12-23T12:40:00+07:00')),
          'Dompet',
          ' · Rp1.200.000',
          'Kategori',
          'Pilih kategori',
          'Biaya admin',
          'Rp2.500 · Biaya bank',
          'No. referensi',
          '2612 2312 4000 0042',
          'Catatan (opsional)',
          'Bayar kos',
          'Pilih kategori.',
        ],
        ['Toko', 'Dari dompet', 'Ke dompet'],
      );
      expect(marks(tester), isEmpty);
      expect(canSave(tester), isFalse);
    });

    testWidgets('a BCA transfer', (tester) async {
      await pumpReview(tester);
      await tapText(tester, 'Pindah dana');
      expectShown(
        [
          'Rekening',
          'BCA ••••1234',
          'Dari dompet',
          'Ke dompet',
          'Pilih dompet',
          'Biaya admin',
          'No. referensi',
          'Pilih dompet tujuan.',
        ],
        ['Penerima', 'Budi Santoso', 'Dompet', 'Kategori'],
      );
    });

    testWidgets('a QRIS payment', (tester) async {
      await pumpReview(tester, proof: testProof(scan: qrisProof()));
      expect(find.text('Rp35.000', findRichText: true), findsOneWidget);
      expectShown(
        ['Toko', 'Kopi Pagi', 'Dompet', 'Kategori', 'No. referensi', 'QR1'],
        ['Pengeluaran', 'Pindah dana', 'Penerima', 'Rekening', 'Biaya admin'],
      );
    });

    testWidgets('without an account there is no row for it', (tester) async {
      await pumpReview(
        tester,
        proof: testProof(scan: bcaProof(transfer: {'to_account': null})),
      );
      expect(find.text('Rekening'), findsNothing);
    });
  });

  testWidgets('the keyboard never replaces a typed name', (tester) async {
    for (final (proof, label) in [
      (testProof(), 'Penerima'),
      (testProof(scan: qrisProof()), 'Toko'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpReview(tester, proof: proof);
      await tester.showKeyboard(find.widgetWithText(TextField, label));
      final keyboard = tester.testTextInput.setClientArgs!;
      expect(keyboard['autocorrect'], isFalse, reason: label);
      expect(keyboard['enableSuggestions'], isFalse, reason: label);
    }
  });

  testWidgets('everything can be corrected', (tester) async {
    final picked = DateTime(2026, 12, 20, 9, 15);
    await pumpReview(tester, picked: picked);
    await tapKey(tester, 'proof-total');
    expect(find.text('Isi jumlah yang dikirim, tanpa biaya admin.'), findsOne);
    await fill(tester, 'total-field', '300000');
    await finishSheet(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Penerima'), 'Ani');
    await tapKey(tester, 'proof-date');
    await choose(tester, 'proof-wallet', 'GoPay');
    await choose(tester, 'proof-category', 'Tagihan');
    await tapKey(tester, 'proof-fee');
    await fill(tester, 'fee-field', '6500');
    await choose(tester, 'fee-category', 'Tagihan');
    await finishSheet(tester);
    expect(find.text('Rp6.500 · Tagihan'), findsOneWidget);
    await tapKey(tester, 'proof-reference');
    await fill(tester, 'reference-field', ' ABC 123 ');
    await finishSheet(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Catatan (opsional)'),
      'kos Januari',
    );
    await tester.pump();

    await tester.tap(save);
    await tester.pumpAndSettle();
    final proof = saved.single;
    expect(proof.total, 300000);
    expect(proof.party, 'Ani');
    expect(proof.occurredAt, picked);
    expect((proof.walletId, proof.categoryId), ('go', 'kos'));
    expect((proof.fee, proof.feeCategoryId), (6500, 'kos'));
    expect((proof.reference, proof.note), ('ABC 123', 'kos Januari'));
  });

  group('the fee', () {
    testWidgets('that was not read can be filled in', (tester) async {
      await pumpReview(
        tester,
        proof: testProof(scan: bcaProof(draft: {'admin_fee': 0})),
      );
      expect(inKey('proof-fee', 'Tidak ada'), findsOneWidget);
      await tapKey(tester, 'proof-fee');
      await fill(tester, 'fee-field', '2500');
      await finishSheet(tester);
      expect(inKey('proof-fee', 'Rp2.500 · Biaya bank'), findsOneWidget);

      await tapKey(tester, 'proof-fee');
      await fill(tester, 'fee-field', '');
      await finishSheet(tester);
      expect(inKey('proof-fee', 'Tidak ada'), findsOneWidget);
    });

    testWidgets('needs a category the first time', (tester) async {
      await pumpReview(tester, proof: testProof(feeCategoryId: null));
      await choose(tester, 'proof-category', 'Tagihan');
      expect(inKey('proof-fee', 'Rp2.500 · Pilih kategori'), findsOneWidget);
      expect(find.text('Pilih kategori biaya admin.'), findsOneWidget);
      expect(canSave(tester), isFalse);

      await tapKey(tester, 'proof-fee');
      await tapKey(tester, 'fee-category');
      expect(find.text('Gaji'), findsNothing, reason: 'an income category');
      expect(find.text('Lama'), findsNothing, reason: 'an archived category');
      await tapText(tester, 'Biaya bank');
      await finishSheet(tester);
      expect(canSave(tester), isTrue);
    });

    testWidgets('stays as it was after "Batal"', (tester) async {
      await pumpReview(tester);
      await tapKey(tester, 'proof-fee');
      await fill(tester, 'fee-field', '9999');
      await cancelSheet(tester);
      expect(inKey('proof-fee', 'Rp2.500 · Biaya bank'), findsOneWidget);
    });
  });

  group('the reference number', () {
    testWidgets('that was not read', (tester) async {
      await pumpReview(
        tester,
        proof: testProof(scan: bcaProof(draft: {'reference_no': null})),
      );
      expect(inKey('proof-reference', 'Tidak terbaca'), findsOneWidget);
    });

    testWidgets('can be cleared', (tester) async {
      await pumpReview(tester);
      await tapKey(tester, 'proof-reference');
      await fill(tester, 'reference-field', '');
      await finishSheet(tester);
      expect(inKey('proof-reference', 'Tidak ada'), findsOneWidget);
    });

    testWidgets('that is long is shown in full', (tester) async {
      final long = '2026122312400000${'9' * 40}';
      await pumpReview(
        tester,
        size: const Size(360, 1600),
        proof: testProof(scan: bcaProof(draft: {'reference_no': long})),
      );
      final text = tester.renderObject<RenderParagraph>(find.text(long));
      expect(text.didExceedMaxLines, isFalse);
      expect(text.size.height, greaterThan(21), reason: 'more than one line');
    });
  });

  group('pindah dana', () {
    testWidgets('with one wallet asks for another', (tester) async {
      await pumpReview(tester, wallets: [bca]);
      await tapText(tester, 'Pindah dana');
      expect(
        find.text('Pindah dana butuh minimal dua dompet aktif.'),
        findsOneWidget,
      );
      expect(find.text('Ke dompet'), findsNothing);
      await tapText(tester, 'Buat dompet');
      expect(walletsAsked, 1);

      // The same screen, now with the new wallet.
      await pumpReview(tester);
      await choose(tester, 'proof-to-wallet', 'GoPay');
      expect(canSave(tester), isTrue);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(saved.single.type, TransactionType.transfer);
      expect((saved.single.walletId, saved.single.toWalletId), ('w1', 'go'));
    });

    testWidgets('never goes to the same wallet', (tester) async {
      await pumpReview(tester);
      await tapText(tester, 'Pindah dana');
      await choose(tester, 'proof-to-wallet', 'GoPay');
      await choose(tester, 'proof-wallet', 'GoPay');
      expect(find.text('Pilih dompet tujuan.'), findsOneWidget);
      expect(inKey('proof-to-wallet', 'GoPay'), findsNothing);
    });

    testWidgets('and back keeps everything', (tester) async {
      await pumpReview(tester);
      await choose(tester, 'proof-category', 'Tagihan');
      await tester.enterText(find.widgetWithText(TextField, 'Penerima'), 'Ani');
      await tapText(tester, 'Pindah dana');
      expect(canSave(tester), isFalse);
      await tapText(tester, 'Pengeluaran');
      expect(find.text('Ani'), findsOneWidget);
      expect(inKey('proof-category', 'Tagihan'), findsOneWidget);
      expect(canSave(tester), isTrue);
    });
  });

  testWidgets('a proof that is not successful', (tester) async {
    await pumpReview(
      tester,
      proof: testProof(
        scan: bcaProof(
          warnings: ['TRANSFER_NOT_SUCCESS'],
          transfer: {'status': 'Sedang diproses'},
        ),
      ),
    );
    await choose(tester, 'proof-category', 'Tagihan');
    const warning =
        'Status di bukti: Sedang diproses. '
        'Simpan hanya kalau uangnya sudah terkirim.';
    final danger = AppColors.of(tester.element(find.text(warning))).danger;
    expect(tester.widget<Text>(find.text(warning)).style!.color, danger);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    expect(find.text('Pastikan dulu uangnya sudah terkirim.'), findsOneWidget);
    expect(canSave(tester), isFalse);

    await tapText(tester, 'Uangnya sudah terkirim');
    expect(find.text('Pastikan dulu uangnya sudah terkirim.'), findsNothing);
    expect(canSave(tester), isTrue);
    await tapText(tester, 'Batalkan');
    expect(canSave(tester), isFalse);
  });

  group('marks', () {
    const texts = [
      'Periksa nominal. AI kurang yakin.',
      'Periksa tanggal. AI kurang yakin.',
      'Periksa nomor referensi. AI kurang yakin.',
    ];
    final doubtful = testProof(
      scan: bcaProof(
        warnings: [
          'LOW_CONFIDENCE:total',
          'LOW_CONFIDENCE:occurred_at',
          'LOW_CONFIDENCE:reference_no',
        ],
      ),
    );

    testWidgets('go away one by one, also after a cancel', (tester) async {
      await pumpReview(tester, proof: doubtful);
      expect(marks(tester), texts);
      await tapKey(tester, 'proof-date');
      expect(marks(tester), [texts[0], texts[2]]);
      await tapKey(tester, 'proof-total');
      await cancelSheet(tester);
      expect(marks(tester), [texts[2]]);
      await tapKey(tester, 'proof-reference');
      await cancelSheet(tester);
      expect(marks(tester), isEmpty);
    });

    testWidgets('never lock "Simpan"', (tester) async {
      await pumpReview(tester, proof: doubtful);
      await choose(tester, 'proof-category', 'Tagihan');
      expect(marks(tester), texts);
      expect(canSave(tester), isTrue);
    });

    testWidgets('a proof that may be recorded already', (tester) async {
      await pumpReview(
        tester,
        proof: testProof(scan: bcaProof(warnings: ['POSSIBLE_DUPLICATE'])),
      );
      expect(marks(tester), ['Bukti ini mungkin sudah dicatat.']);
      await choose(tester, 'proof-category', 'Tagihan');
      expect(canSave(tester), isTrue);
    });
  });

  testWidgets('before the opening balance of both wallets', (tester) async {
    final later = DateTime(2026, 12, 24);
    await pumpReview(
      tester,
      wallets: [
        testWallet(isPrimary: true, openingBalanceAt: later),
        testWallet(id: 'go', name: 'GoPay', openingBalanceAt: later),
      ],
    );
    Finder notice(String names) => find.descendant(
      of: find.byType(BalanceNotice),
      matching: find.textContaining('sebelum saldo awal $names.'),
    );
    expect(notice('BCA'), findsOneWidget);
    await tapText(tester, 'Pindah dana');
    await choose(tester, 'proof-to-wallet', 'GoPay');
    expect(notice('BCA dan GoPay'), findsOneWidget);
  });

  testWidgets('the photo opens and closes', (tester) async {
    await pumpReview(tester);
    await tapText(tester, 'Lihat foto bukti');
    expect(find.bySemanticsLabel('Foto bukti'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Periksa bukti'), findsOneWidget);
  });

  group('saving', () {
    testWidgets('two quick taps send it once', (tester) async {
      final reply = Completer<void>();
      await pumpReview(
        tester,
        onSubmit: (proof) {
          saved.add(proof);
          return reply.future;
        },
      );
      await choose(tester, 'proof-category', 'Tagihan');
      await tester.tap(save);
      await tester.tap(save);
      await tester.pump();
      expect(canSave(tester), isFalse);

      // Nothing can be changed while it is being saved.
      await tester.tap(find.byKey(const Key('proof-fee')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fee-field')), findsNothing);

      reply.complete();
      await tester.pumpAndSettle();
      expect(canSave(tester), isFalse, reason: 'its screen is closing');
      expect(saved, hasLength(1));
    });

    testWidgets('a rejected save keeps every correction', (tester) async {
      var fail = true;
      await pumpReview(
        tester,
        size: const Size(400, 640),
        onSubmit: (proof) async {
          saved.add(proof);
          if (fail) throw const AppFailure('Tidak ada koneksi internet.');
        },
      );
      await choose(tester, 'proof-category', 'Tagihan');
      await scrollSheetToEnd(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Catatan (opsional)'),
        'kos Januari',
      );
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
      expectErrorShown(tester, 'proof-error');
      expect(canSave(tester), isTrue);

      fail = false;
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('proof-error')), findsNothing);
      expect(saved, hasLength(2));
      expect(saved.first, saved.last);
      expect(saved.last.note, 'kos Januari');
    });
  });

  testWidgets('for a screen reader', (tester) async {
    await pumpReview(tester);
    expect(
      tester.getSemantics(find.byKey(const Key('proof-total'))),
      isSemantics(isButton: true, label: 'Nominal', value: 'Rp250.000'),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('proof-status'))),
      isSemantics(isLiveRegion: true, label: 'Pilih kategori.'),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('proof-fee'))),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        label: 'Biaya admin\nRp2.500 · Biaya bank',
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('proof-account'))),
      isSemantics(isButton: false, label: 'Rekening\nBCA ••••1234'),
    );
  });

  // Last: a loaded font stays loaded.
  group('on every screen', () {
    setUpAll(loadAppFont);

    final full = testProof(
      scan: bcaProof(
        draft: {
          'merchant_or_party': 'Muhammad Budi Santoso Wijayakusuma',
          'total': 999999999999999,
          'admin_fee': 1250000,
        },
        transfer: {'to_bank': 'BANK CENTRAL ASIA', 'status': null},
        warnings: [
          'TRANSFER_NOT_SUCCESS',
          'LOW_CONFIDENCE:total',
          'LOW_CONFIDENCE:occurred_at',
          'LOW_CONFIDENCE:reference_no',
          'POSSIBLE_DUPLICATE',
        ],
      ),
    );

    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('360 px wide, text × $scale, dark: $dark', (tester) async {
          useTextScale(tester, scale);
          if (dark) useDarkMode(tester);
          await pumpReview(tester, proof: full, size: const Size(360, 4000));
          for (final type in ['Pindah dana', 'Pengeluaran']) {
            await tapText(tester, type);
            expectWholeWords(tester, 'Rp1.250.000 · Biaya bank');
            expectWholeWords(tester, 'BANK CENTRAL ASIA ••••1234');
            final total = tester.renderObject<RenderParagraph>(
              find.text('Rp999.999.999.999.999', findRichText: true),
            );
            expect(total.didExceedMaxLines, isFalse);
            expect(tester.takeException(), isNull);
          }
          await tapKey(tester, 'proof-fee');
          await cancelSheet(tester);
          await tapKey(tester, 'proof-reference');
          await cancelSheet(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
