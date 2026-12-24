import 'dart:async';
import 'dart:typed_data';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/home/home_screen.dart';
import 'package:danasense/features/scan/presentation/scan_screen.dart';
import 'package:danasense/features/transactions/presentation/transaction_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_category_repository.dart';
import '../helpers/fake_photo_source.dart';
import '../helpers/fake_scan_repository.dart';
import '../helpers/fake_shared_photo_source.dart';
import '../helpers/fake_transaction_repository.dart';
import '../helpers/fake_wallet_repository.dart';
import '../helpers/fixtures.dart';
import '../helpers/proofs.dart';

/// Photos from the share menu, with the whole app (Phase 5 spec §7.5).
void main() {
  const offline = AppFailure('Tidak ada koneksi internet. Coba lagi.');
  const finishSetup = 'Selesaikan dulu pengaturan awal, lalu bagikan lagi.';
  const question = 'Buang hasil scan?';
  final screen = find.byType(ScanScreen, skipOffstage: false);
  final review = find.text('Periksa bukti');

  /// Another photo than [testPhoto].
  final otherPhoto = Uint8List.fromList([...testPhoto, 0]);

  late FakeAuthRepository auth;
  late FakeWalletRepository wallets;
  late FakeCategoryRepository categories;
  late FakeTransactionRepository transactions;
  late FakeScanRepository scans;
  late FakePhotoSource photos;
  late FakeSharedPhotoSource shared;

  setUp(() {
    auth = FakeAuthRepository(signedIn: true);
    wallets = FakeWalletRepository(initial: [testWallet(isPrimary: true)]);
    categories = FakeCategoryRepository(
      initial: [
        testCategory(name: 'Makan'),
        testCategory(id: 'bank', name: 'Biaya bank', sortOrder: 1),
      ],
    );
    transactions = FakeTransactionRepository();
    scans = FakeScanRepository(result: bcaProof(), transactions: transactions)
      ..feeCategoryId = 'bank';
    photos = FakePhotoSource();
    shared = FakeSharedPhotoSource();
  });

  Future<void> start(WidgetTester tester) => pumpApp(
    tester,
    auth: auth,
    wallets: wallets,
    categories: categories,
    transactions: transactions,
    scans: scans,
    photos: photos,
    shared: shared,
    now: () => DateTime(2026, 12, 23, 14, 5),
    size: const Size(400, 1400),
  );

  Future<void> share(WidgetTester tester, [Uint8List? photo]) async {
    shared.share(photo);
    await tester.pumpAndSettle();
  }

  /// For a screen that shows a spinner.
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  int reads() => scans.calls.where((call) => call.startsWith('read:')).length;

  void expectReadOnce() {
    expect(reads(), 1);
    expect(screen, findsOneWidget);
    expect(review, findsOneWidget);
  }

  group('the app was closed', () {
    testWidgets('it is read as soon as the data is there', (tester) async {
      shared.share();
      await start(tester);
      expectReadOnce();
      await tester.tap(find.byTooltip('Batal'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Buang');
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('it waits for a load that failed first', (tester) async {
      wallets.listError = offline;
      shared.share();
      await start(tester);
      expect(find.text('Gagal memuat data'), findsOneWidget);
      expect(reads(), 0);

      wallets
        ..listError = null
        ..listHold = Completer();
      await tester.tap(find.text('Coba lagi'));
      await pumpFrames(tester);
      expect(reads(), 0);

      wallets.listHold!.complete();
      await tester.pumpAndSettle();
      expectReadOnce();
    });

    testWidgets('it is dropped when the user signs out first', (tester) async {
      wallets.listError = offline;
      shared.share();
      await start(tester);
      await tapText(tester, 'Keluar');
      wallets.listError = null;
      await auth.signInWithGoogle();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(reads(), 0);
    });
  });

  group('before the setup is done it is dropped', () {
    Future<void> expectDropped(
      WidgetTester tester,
      Future<void> Function() finish,
    ) async {
      await start(tester);
      await share(tester);
      expect(find.text(finishSetup), findsOneWidget);
      expect(screen, findsNothing);
      await finish();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(screen, findsNothing);
      expect(reads(), 0);
    }

    testWidgets('not signed in', (tester) async {
      auth = FakeAuthRepository();
      await expectDropped(tester, auth.signInWithGoogle);
    });

    testWidgets('no wallet', (tester) async {
      wallets = FakeWalletRepository();
      await expectDropped(tester, () async {
        await tester.enterText(find.byType(TextField).first, 'BCA');
        await tester.pump();
        await tester.tap(find.byType(FilledButton).last);
      });
    });

    testWidgets('no category', (tester) async {
      categories = FakeCategoryRepository();
      await start(tester);
      await share(tester);
      expect(find.text(finishSetup), findsOneWidget);
      expect(screen, findsNothing);
      expect(reads(), 0);
    });
  });

  testWidgets('a form under it keeps its text', (tester) async {
    await start(tester);
    await tapText(tester, 'Tambah');
    await tester.enterText(find.byKey(const Key('line-amount-0')), '43000');
    await share(tester);
    expectReadOnce();

    await tester.tap(find.byKey(const Key('proof-category')));
    await tester.pumpAndSettle();
    await tapText(tester, 'Makan');
    await tapText(tester, 'Simpan');
    expect(transactions.stored, hasLength(2));
    expect(screen, findsNothing);
    expect(find.byType(TransactionForm), findsOneWidget);
    expect(find.text('43.000'), findsOneWidget);
  });

  group('while Scan is open', () {
    testWidgets('choosing, and after a failure', (tester) async {
      await start(tester);
      await tapText(tester, 'Scan');
      scans.failNext = offline;
      await share(tester);
      expect(find.text('Coba lagi'), findsOneWidget);
      await share(tester, otherPhoto);
      expect(scans.lastPhoto, otherPhoto);
      expect(review, findsOneWidget);
      expect(screen, findsOneWidget);
    });

    testWidgets('a camera photo that comes later is ignored', (tester) async {
      await start(tester);
      await tapText(tester, 'Scan');
      photos.hold = Completer();
      await tester.tap(find.text('Foto struk atau bukti'));
      await share(tester, otherPhoto);
      expect(review, findsOneWidget);
      photos.hold!.complete();
      await tester.pumpAndSettle();
      expect(scans.lastPhoto, otherPhoto);
      expectReadOnce();
    });

    testWidgets('and so is a camera that fails later', (tester) async {
      await start(tester);
      await tapText(tester, 'Scan');
      photos
        ..hold = Completer()
        ..failNext = const AppFailure('Pesan kamera');
      await tester.tap(find.text('Foto struk atau bukti'));
      await share(tester, otherPhoto);
      photos.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Pesan kamera'), findsNothing);
      expectReadOnce();
    });

    testWidgets('while another photo is read', (tester) async {
      await start(tester);
      scans.hold = Completer();
      shared.share();
      await pumpFrames(tester);
      expect(find.text('Membaca foto…'), findsOneWidget);
      shared.share(otherPhoto);
      await pumpFrames(tester);
      expect(scans.cancelled, 1);
      expect(reads(), 2);
      expect(scans.lastPhoto, otherPhoto);
      scans.hold!.complete();
      await tester.pumpAndSettle();
      expect(review, findsOneWidget);
      expect(screen, findsOneWidget);
    });

    testWidgets('two at once open one screen', (tester) async {
      await start(tester);
      shared
        ..share()
        ..share(otherPhoto);
      await tester.pumpAndSettle();
      expect(scans.lastPhoto, otherPhoto);
      expect(screen, findsOneWidget);
      expect(review, findsOneWidget);
    });
  });

  group('while checking', () {
    /// To "Periksa bukti" with a corrected name.
    Future<void> check(WidgetTester tester) async {
      await start(tester);
      await share(tester);
      await tester.enterText(find.text('Budi Santoso'), 'Pak Budi');
      await tester.pump();
    }

    testWidgets('"Buang" reads the new one', (tester) async {
      await check(tester);
      await share(tester, otherPhoto);
      expect(find.text(question), findsOneWidget);
      expect(reads(), 1);
      scans.result = qrisProof();
      await tapText(tester, 'Buang');
      expect(scans.lastPhoto, otherPhoto);
      expect(find.text('Pak Budi'), findsNothing);
      expect(find.text('Toko'), findsOneWidget);
      expect(screen, findsOneWidget);
    });

    testWidgets('"Batal" keeps everything and drops the new one', (
      tester,
    ) async {
      await check(tester);
      await share(tester, otherPhoto);
      await tapText(tester, 'Batal');
      expect(find.text('Pak Budi'), findsOneWidget);
      expect(reads(), 1);

      // Nothing is left behind for the next time either.
      await tester.tap(find.byTooltip('Batal'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Buang');
      await tapText(tester, 'Scan');
      expect(find.text('Pilih dari galeri'), findsOneWidget);
      expect(reads(), 1);
    });

    testWidgets('two more: one question, and the newest is read', (
      tester,
    ) async {
      await check(tester);
      await share(tester);
      await share(tester, otherPhoto);
      expect(find.text(question), findsOneWidget);
      await tapText(tester, 'Buang');
      expect(find.text(question), findsNothing);
      expect(reads(), 2);
      expect(scans.lastPhoto, otherPhoto);
    });

    testWidgets('one that comes while ✕ asks the same', (tester) async {
      await check(tester);
      await tester.tap(find.byTooltip('Batal'));
      await tester.pumpAndSettle();
      await share(tester, otherPhoto);
      expect(find.text(question), findsOneWidget);
      await tapText(tester, 'Buang');
      expect(scans.lastPhoto, otherPhoto);
      expect(review, findsOneWidget);
    });

    for (final (name, open, title) in [
      (
        'the fee sheet',
        (WidgetTester tester) async {
          await tester.tap(find.byKey(const Key('proof-fee')));
          await tester.pumpAndSettle();
        },
        find.byKey(const Key('fee-field')),
      ),
      (
        '"Dompet baru"',
        (WidgetTester tester) async {
          await tapText(tester, 'Pindah dana');
          await tapText(tester, 'Buat dompet');
        },
        find.text('Dompet baru'),
      ),
    ]) {
      testWidgets('with $name above it', (tester) async {
        await check(tester);
        await open(tester);
        expect(title, findsOneWidget);
        await share(tester, otherPhoto);
        await tapText(tester, 'Batal');
        expect(title, findsOneWidget);
        expect(reads(), 1);

        await share(tester, otherPhoto);
        await tapText(tester, 'Buang');
        expect(title, findsNothing);
        expect(review, findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(reads(), 2);
      });
    }

    testWidgets('while saving it is dropped, and the save goes on', (
      tester,
    ) async {
      await check(tester);
      await tester.tap(find.byKey(const Key('proof-category')));
      await tester.pumpAndSettle();
      await tapText(tester, 'Makan');
      scans.hold = Completer();
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await share(tester, otherPhoto);
      expect(
        find.text('Tunggu sampai selesai disimpan, lalu bagikan lagi.'),
        findsOneWidget,
      );
      expect(find.text(question), findsNothing);
      scans.hold!.complete();
      await tester.pumpAndSettle();
      expect(transactions.stored, hasLength(2));
      expect(screen, findsNothing);
      expect(reads(), 1);
    });
  });

  testWidgets('a photo that cannot be used', (tester) async {
    const message = 'Foto tidak bisa dibaca. Coba foto lain.';
    await start(tester);
    shared.fail(message);
    await tester.pumpAndSettle();
    expect(find.text(message), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(screen, findsNothing);
    await share(tester);
    expectReadOnce();
  });
}
