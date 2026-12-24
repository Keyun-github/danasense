import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/home/home_screen.dart';
import 'package:danasense/features/scan/data/receipt_photo_source.dart';
import 'package:danasense/features/scan/domain/scan_result.dart';
import 'package:danasense/features/scan/presentation/scan_screen.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/presentation/riwayat_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_photo_source.dart';
import '../../helpers/fake_scan_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/proofs.dart';
import '../../helpers/receipts.dart';
import '../../helpers/theme_harness.dart';

void main() {
  const offline = 'Tidak ada koneksi internet. Coba lagi.';
  final save = find.widgetWithText(FilledButton, 'Simpan');
  final screen = find.byType(ScanScreen);

  late FakeWalletRepository wallets;
  late FakeTransactionRepository transactions;
  late FakeScanRepository scans;
  late FakePhotoSource photos;

  setUp(() {
    wallets = FakeWalletRepository(
      initial: [
        testWallet(id: 'go', name: 'GoPay'),
        testWallet(isPrimary: true),
      ],
    );
    transactions = FakeTransactionRepository();
    scans = FakeScanRepository(transactions: transactions);
    photos = FakePhotoSource();
  });

  /// From Beranda to the scan screen.
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(400, 1600),
  }) async {
    await pumpApp(
      tester,
      wallets: wallets,
      categories: FakeCategoryRepository(
        initial: [
          testCategory(name: 'Makan'),
          testCategory(id: 'bank', name: 'Biaya bank', sortOrder: 1),
        ],
      ),
      transactions: transactions,
      scans: scans,
      photos: photos,
      now: () => DateTime(2026, 12, 23, 14, 5),
      size: size,
    );
    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  /// To "Periksa struk", with everything filled in.
  Future<void> fillIn(WidgetTester tester) async {
    await open(tester);
    await tapText(tester, 'Foto struk atau bukti');
    await tapText(tester, 'Kategori untuk semua barang');
    await tapText(tester, 'Makan');
    await tapText(tester, 'Pakai total Rp92.900');
  }

  Future<void> close(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  void expectChoosing() {
    expect(find.text('Scan'), findsOneWidget);
    expect(find.text('Pilih dari galeri'), findsOneWidget);
  }

  group('choosing a photo', () {
    testWidgets('camera, gallery and what happens to the photo', (
      tester,
    ) async {
      await open(tester);
      expectChoosing();
      expect(find.text('Foto struk atau bukti'), findsOneWidget);
      expect(
        find.text(
          'Foto dikirim ke layanan AI untuk dibaca. DanaSense tidak '
          'menyimpan fotonya.',
        ),
        findsOneWidget,
      );
      expect(save, findsNothing);

      photos.photo = null;
      await tapText(tester, 'Foto struk atau bukti');
      await tapText(tester, 'Pilih dari galeri');
      expect(photos.asked, [PhotoOrigin.camera, PhotoOrigin.gallery]);
      expectChoosing();
      expect(find.byType(SnackBar), findsNothing);
      expect(scans.calls, isEmpty);

      await close(tester);
      expect(screen, findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('a second tap opens nothing', (tester) async {
      photos
        ..photo = null
        ..hold = Completer();
      await open(tester);
      await tester.tap(find.text('Foto struk atau bukti'));
      await tester.tap(find.text('Foto struk atau bukti'));
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pump();
      expect(photos.asked, [PhotoOrigin.camera]);

      photos.hold!.complete();
      photos.hold = null;
      await tester.pumpAndSettle();
      await tapText(tester, 'Pilih dari galeri');
      expect(photos.asked, hasLength(2));
    });

    testWidgets('a photo that cannot be used', (tester) async {
      photos.failNext = const AppFailure(
        'Foto tidak bisa dibaca. Coba foto lain.',
      );
      await open(tester);
      await tapText(tester, 'Foto struk atau bukti');
      expect(
        find.widgetWithText(
          SnackBar,
          'Foto tidak bisa dibaca. Coba foto lain.',
        ),
        findsOneWidget,
      );
      expectChoosing();
    });
  });

  group('reading', () {
    for (final (name, leave) in [('✕', close), ('back', systemBack)]) {
      testWidgets('$name stops it; the late answer changes nothing', (
        tester,
      ) async {
        scans.hold = Completer();
        await open(tester);
        await tester.tap(find.text('Foto struk atau bukti'));
        await tester.pump();
        await tester.pump();
        expect(find.text('Membaca foto…'), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
        expect(scans.lastPhoto, testPhoto);

        await leave(tester);
        expectChoosing();
        expect(scans.cancelled, 1);

        scans.hold!.complete();
        await tester.pumpAndSettle();
        expectChoosing();
      });
    }

    testWidgets('leaving the screen stops it too', (tester) async {
      scans.hold = Completer();
      await open(tester);
      await tester.tap(find.text('Foto struk atau bukti'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      expect(scans.cancelled, 1);
      scans.hold!.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('failed', () {
    const busy = 'Pembaca foto sedang sibuk. Coba lagi sebentar.';

    Future<void> fail(WidgetTester tester) async {
      scans.failNext = const AppFailure(busy);
      await open(tester);
      await tapText(tester, 'Foto struk atau bukti');
      expect(find.text(busy), findsOneWidget);
    }

    testWidgets('try again sends the same photo', (tester) async {
      await fail(tester);
      photos.photo = null;
      await tapText(tester, 'Coba lagi');
      expect(scans.calls, hasLength(2));
      expect(scans.lastPhoto, testPhoto);
      expect(photos.asked, hasLength(1));
      expect(find.text('Periksa struk'), findsOneWidget);
    });

    testWidgets('another photo', (tester) async {
      await fail(tester);
      await tapText(tester, 'Foto ulang');
      expectChoosing();
    });

    testWidgets('by hand: the form takes the place of this screen', (
      tester,
    ) async {
      await fail(tester);
      await tapText(tester, 'Catat manual');
      expect(find.text('Tambah transaksi'), findsOneWidget);
      await close(tester);
      expect(screen, findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('no document that the app knows', (tester) async {
      scans.result = warungSari(draft: {'doc_type': 'unknown'});
      await open(tester);
      await tapText(tester, 'Foto struk atau bukti');
      expect(
        find.text(
          'Ini tidak terlihat seperti struk, bukti transfer BCA, atau bukti '
          'QRIS. Coba foto yang lebih jelas atau catat manual.',
        ),
        findsOneWidget,
      );
      expect(find.text('Catat manual'), findsOneWidget);
    });
  });

  testWidgets('from photo to Beranda', (tester) async {
    await fillIn(tester);
    expect(scans.calls, ['read:${testPhoto.length}']);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Transaksi disimpan'), findsOneWidget);
    expect(screen, findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.textContaining('92.900', findRichText: true), findsWidgets);

    final receipt = scans.lastReceipt!;
    expect(receipt.walletId, 'w1', reason: 'the primary wallet');
    expect(transactions.stored.single.totalAmount, 92900);
    expect(scans.calls.last, endsWith(':e1'));
  });

  group('leaving "Periksa struk"', () {
    testWidgets('asks first, and keeps the corrections', (tester) async {
      await fillIn(tester);
      for (final leave in [close, systemBack]) {
        await leave(tester);
        expect(find.text('Buang hasil scan?'), findsOneWidget);
        await tapText(tester, 'Batal');
        expect(
          find.text('Selisih Rp900 dibagi ke tiap barang'),
          findsOneWidget,
        );
      }

      await close(tester);
      await tapText(tester, 'Buang');
      expect(screen, findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(scans.calls, hasLength(1), reason: 'only the reading');
      expect(transactions.stored, isEmpty);
    });

    testWidgets('does nothing while saving', (tester) async {
      await fillIn(tester);
      scans.hold = Completer();
      await tester.tap(save);
      await tester.pump();
      await close(tester);
      await systemBack(tester);
      expect(find.text('Buang hasil scan?'), findsNothing);
      expect(find.text('Periksa struk'), findsOneWidget);

      scans.hold!.complete();
      await tester.pumpAndSettle();
      expect(screen, findsNothing);
    });
  });

  group('a save that fails', () {
    testWidgets('can be repeated, and is recorded once', (tester) async {
      await fillIn(tester);
      scans.failNext = const AppFailure(offline);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
      expect(find.text('Selisih Rp900 dibagi ke tiap barang'), findsOneWidget);

      // This one is stored, but nobody hears about it.
      scans.loseNextReply = true;
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);

      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(screen, findsNothing);
      final saves = scans.calls.skip(1).toList();
      expect(saves, hasLength(3));
      expect(saves.toSet(), hasLength(1), reason: 'the same id each time');
      expect(transactions.stored, hasLength(1));
    });

    testWidgets('can still be thrown away, but may be recorded already', (
      tester,
    ) async {
      await fillIn(tester);
      await close(tester);
      expect(find.textContaining('belum dicatat'), findsOneWidget);
      await tapText(tester, 'Batal');

      scans.loseNextReply = true;
      await tester.tap(save);
      await tester.pumpAndSettle();
      await close(tester);
      expect(find.textContaining('belum dicatat'), findsNothing);
      expect(find.textContaining('Cek di Riwayat'), findsOneWidget);
      await tapText(tester, 'Buang');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.textContaining('92.900', findRichText: true), findsWidgets);
    });

    testWidgets('and is thrown away without internet', (tester) async {
      await fillIn(tester);
      scans.failNext = const AppFailure(offline);
      await tester.tap(save);
      await tester.pumpAndSettle();
      wallets.listError = const AppFailure(offline);
      await close(tester);
      await tapText(tester, 'Buang');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Gagal memuat data'), findsNothing);
    });
  });

  testWidgets('closes also when an item was opened in the same moment', (
    tester,
  ) async {
    await fillIn(tester);
    scans.hold = Completer();
    await tester.tap(save);
    await tester.tap(find.text('Shampo'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah barang'), findsOneWidget);
    scans.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Ubah barang'), findsNothing);
    expect(screen, findsNothing);
    expect(transactions.stored, hasLength(1));
  });

  testWidgets('each scan is a transaction of its own', (tester) async {
    await fillIn(tester);
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tapText(tester, 'Scan');
    await tapText(tester, 'Foto struk atau bukti');
    await tapText(tester, 'Kategori untuk semua barang');
    await tapText(tester, 'Makan');
    await tapText(tester, 'Pakai total Rp92.900');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(transactions.stored, hasLength(2));
  });

  testWidgets('closes for good when all reloads end within one frame', (
    tester,
  ) async {
    await fillIn(tester);
    wallets.listHold = Completer();
    transactions.holdReads = Completer();
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(screen, findsOneWidget);
    wallets.listHold!.complete();
    await tester.idle();
    transactions.holdReads!.complete();
    await tester.pumpAndSettle();
    expect(screen, findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a reload that hangs does not lock the screen', (tester) async {
    await fillIn(tester);
    transactions.holdReads = Completer();
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(seconds: 11));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Transaksi disimpan'), findsOneWidget);
    expect(screen, findsNothing);
    transactions.holdReads!.complete();
    await tester.pumpAndSettle();
  });

  group('a proof', () {
    /// To "Periksa bukti" for [scan].
    Future<void> openProof(WidgetTester tester, ScanResult scan) async {
      scans.result = scan;
      await open(tester);
      await tapText(tester, 'Foto struk atau bukti');
    }

    Future<void> chooseCategory(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('proof-category')));
      await tester.pumpAndSettle();
      await tapText(tester, 'Makan');
    }

    Future<void> tapSave(WidgetTester tester) async {
      await tester.tap(save);
      await tester.pumpAndSettle();
    }

    List<String> saves() => [
      for (final call in scans.calls)
        if (call.startsWith('saveProof')) call,
    ];

    testWidgets('of BCA, from photo to Beranda', (tester) async {
      scans.feeCategoryId = 'bank';
      await openProof(tester, bcaProof());
      expect(find.text('Periksa bukti'), findsOneWidget);
      expect(find.text('Rp2.500 · Biaya bank'), findsOneWidget);
      await chooseCategory(tester);
      await tapSave(tester);
      expect(find.text('Transaksi disimpan'), findsOneWidget);
      expect(screen, findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(scans.lastProof!.walletId, 'w1', reason: 'the primary wallet');
      expect(saves().single, endsWith(':e2'));
      expect(transactions.stored.map((t) => t.totalAmount), [250000, 2500]);
    });

    testWidgets('of QRIS has no fee', (tester) async {
      await openProof(tester, qrisProof());
      expect(scans.calls, isNot(contains('feeCategory')));
      await chooseCategory(tester);
      await tapSave(tester);
      expect(transactions.stored.single.totalAmount, 35000);
    });

    testWidgets('opens when the fee category cannot be loaded', (tester) async {
      scans.feeCategoryError = const AppFailure(offline);
      await openProof(tester, bcaProof());
      expect(find.text('Rp2.500 · Pilih kategori'), findsOneWidget);
      expect(find.text(offline), findsNothing);
    });

    testWidgets('cancelled while the fee category loads', (tester) async {
      scans
        ..result = bcaProof()
        ..holdFeeCategory = Completer();
      await open(tester);
      await tester.tap(find.text('Foto struk atau bukti'));
      await tester.pump();
      await tester.pump();
      expect(scans.calls.last, 'feeCategory');
      expect(find.text('Membaca foto…'), findsOneWidget);
      await close(tester);
      expectChoosing();
      scans.holdFeeCategory!.complete();
      await tester.pumpAndSettle();
      expectChoosing();
    });

    group('that is recorded already', () {
      final recorded = bcaProof(
        draft: {'occurred_at': '2026-11-05T09:00:00+07:00'},
        warnings: ['ALREADY_RECORDED'],
      );

      testWidgets('is not checked again', (tester) async {
        await openProof(tester, recorded);
        expect(
          find.text('Bukti ini sudah tercatat. Cek di Riwayat.'),
          findsOneWidget,
        );
        expect(find.text('Periksa bukti'), findsNothing);
        expect(scans.calls, isNot(contains('feeCategory')));
        await tapText(tester, 'Scan yang lain');
        expectChoosing();
      });

      testWidgets('is shown in the month of the proof', (tester) async {
        transactions.stored = [
          testTransaction(
            occurredAt: DateTime(2026, 11, 5, 9),
            merchantOrParty: 'Budi Santoso',
          ),
        ];
        await openProof(tester, recorded);
        await tapText(tester, 'Buka Riwayat');
        expect(screen, findsNothing);
        expect(find.byType(RiwayatScreen), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
      });

      testWidgets('can be left', (tester) async {
        await openProof(tester, recorded);
        await close(tester);
        expect(find.byType(HomeScreen), findsOneWidget);
      });
    });

    testWidgets('can be repeated after changing the type', (tester) async {
      scans.feeCategoryId = 'bank';
      await openProof(tester, bcaProof());
      await chooseCategory(tester);
      scans.loseNextReply = true;
      await tapSave(tester);
      expect(find.text(offline), findsOneWidget);

      await tapText(tester, 'Pindah dana');
      await tester.tap(find.byKey(const Key('proof-to-wallet')));
      await tester.pumpAndSettle();
      await tapText(tester, 'GoPay');
      await tapSave(tester);
      expect(screen, findsNothing);
      expect(saves(), hasLength(2));
      expect(saves().toSet(), hasLength(1), reason: 'the same id each time');
      final [moved, fee] = transactions.stored;
      expect(moved.type, TransactionType.transfer);
      expect((moved.totalAmount, fee.totalAmount), (250000, 2500));
    });

    testWidgets('with a reference number of another payment', (tester) async {
      const refused =
          'Bukti atau nomor referensi ini sudah tercatat. Cek di Riwayat. '
          'Kalau ini pembayaran lain, kosongkan No. referensi.';
      scans.feeCategoryId = 'bank';
      await openProof(tester, bcaProof());
      await chooseCategory(tester);
      scans.failNext = const AppFailure(refused, code: '23505');
      await tapSave(tester);
      expect(find.text(refused), findsOneWidget);

      await tester.tap(find.byKey(const Key('proof-reference')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reference-field')), '');
      await tapText(tester, 'Selesai');
      await tapSave(tester);
      expect(screen, findsNothing);
      expect(scans.lastProof!.reference, isEmpty);
      expect(transactions.stored, hasLength(2), reason: 'with its fee');
    });

    testWidgets('is thrown away only after a question', (tester) async {
      scans.feeCategoryId = 'bank';
      await openProof(tester, bcaProof());
      await chooseCategory(tester);
      await close(tester);
      expect(
        find.text('Bukti ini belum dicatat. Yang sudah kamu isi ikut hilang.'),
        findsOneWidget,
      );
      await tapText(tester, 'Batal');
      expect(find.text('Periksa bukti'), findsOneWidget);

      scans.failNext = const AppFailure(offline);
      await tapSave(tester);
      await close(tester);
      expect(
        find.text(
          'Bukti ini mungkin sudah dicatat walau tadi gagal disimpan. '
          'Cek di Riwayat.',
        ),
        findsOneWidget,
      );
      await tapText(tester, 'Buang');
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('with a new wallet made on the way', (tester) async {
      wallets = FakeWalletRepository(initial: [testWallet(isPrimary: true)]);
      await openProof(tester, bcaProof());
      await tapText(tester, 'Pindah dana');
      await tapText(tester, 'Buat dompet');
      expect(find.text('Dompet baru'), findsOneWidget);
      await close(tester);
      expect(find.text('Periksa bukti'), findsOneWidget);
      expect(find.text('Dari dompet'), findsOneWidget);
    });
  });

  testWidgets('a small screen with large text', (tester) async {
    useTextScale(tester, 2);
    scans.failNext = const AppFailure(
      'Kuota pembaca foto hari ini habis. Coba besok atau catat manual.',
    );
    await open(tester, size: const Size(320, 568));
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Foto struk atau bukti');
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Catat manual'));
    expect(tester.takeException(), isNull);
  });
}
