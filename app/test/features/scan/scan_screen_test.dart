import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/home/home_screen.dart';
import 'package:danasense/features/scan/data/receipt_photo_source.dart';
import 'package:danasense/features/scan/presentation/scan_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_photo_source.dart';
import '../../helpers/fake_scan_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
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
        initial: [testCategory(name: 'Makan')],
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
    await tapText(tester, 'Foto struk');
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
    expect(find.text('Scan struk'), findsOneWidget);
    expect(find.text('Pilih dari galeri'), findsOneWidget);
  }

  group('choosing a photo', () {
    testWidgets('camera, gallery and what happens to the photo', (
      tester,
    ) async {
      await open(tester);
      expectChoosing();
      expect(find.text('Foto struk'), findsOneWidget);
      expect(
        find.text(
          'Foto dikirim ke layanan AI untuk dibaca. DanaSense tidak '
          'menyimpan fotonya.',
        ),
        findsOneWidget,
      );
      expect(save, findsNothing);

      photos.photo = null;
      await tapText(tester, 'Foto struk');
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
      await tester.tap(find.text('Foto struk'));
      await tester.tap(find.text('Foto struk'));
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
      await tapText(tester, 'Foto struk');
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
        await tester.tap(find.text('Foto struk'));
        await tester.pump();
        await tester.pump();
        expect(find.text('Membaca struk…'), findsOneWidget);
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
      await tester.tap(find.text('Foto struk'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      expect(scans.cancelled, 1);
      scans.hold!.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('failed', () {
    const busy = 'Pembaca struk sedang sibuk. Coba lagi sebentar.';

    Future<void> fail(WidgetTester tester) async {
      scans.failNext = const AppFailure(busy);
      await open(tester);
      await tapText(tester, 'Foto struk');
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

    testWidgets('something else than a receipt', (tester) async {
      await open(tester);
      for (final (type, message) in [
        (
          'unknown',
          'Ini tidak terlihat seperti struk. Coba foto lebih dekat dan '
              'terang.',
        ),
        (
          'bca_transfer',
          'Bukti transfer dan QRIS belum didukung. Catat manual dulu.',
        ),
      ]) {
        scans.result = warungSari(draft: {'doc_type': type});
        await tapText(tester, 'Foto struk');
        expect(find.text(message), findsOneWidget);
        expect(find.text('Periksa struk'), findsNothing);
        await tapText(tester, 'Foto ulang');
      }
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
    await tapText(tester, 'Foto struk');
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

  testWidgets('a small screen with large text', (tester) async {
    useTextScale(tester, 2);
    scans.failNext = const AppFailure(
      'Kuota pembaca struk hari ini habis. Coba besok atau catat manual.',
    );
    await open(tester, size: const Size(320, 568));
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Foto struk');
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Catat manual'));
    expect(tester.takeException(), isNull);
  });
}
