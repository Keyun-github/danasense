import 'dart:async';

import 'package:danasense/app/demo_mode.dart';
import 'package:danasense/app/router.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/categories/data/category_repository.dart';
import 'package:danasense/features/wallets/data/wallet_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_category_repository.dart';
import '../helpers/fake_photo_source.dart';
import '../helpers/fake_scan_repository.dart';
import '../helpers/fake_wallet_repository.dart';
import '../helpers/fixtures.dart';

void main() {
  const mark = 'Demo, data contoh';
  const link = 'Lihat kode di GitHub';
  const closing =
      'Semua data di sini karangan. Muat ulang halaman untuk '
      'mengembalikannya seperti awal.';
  const explanation =
      'Di demo ini hasil bacanya sudah disiapkan. Di aplikasi Android, foto '
      'struk atau bukti dibaca oleh AI.';
  const samples = ['Struk minimarket', 'Bukti transfer BCA', 'Bukti QRIS'];

  late DemoMode demo;
  late int opened;
  late FakeScanRepository scans;

  setUp(() {
    opened = 0;
    scans = FakeScanRepository();
    demo = DemoMode(
      samples: [
        for (final title in samples)
          DemoSample(
            title: title,
            subtitle: 'Keterangan $title',
            // Its own bytes, so that it is clear which one was opened.
            photo: Uint8List.fromList(testPhoto),
          ),
      ],
      openSource: () => opened++,
    );
  });

  Future<void> start(
    WidgetTester tester, {
    bool inDemo = true,
    Size size = const Size(400, 1400),
  }) => pumpApp(
    tester,
    demo: inDemo ? demo : null,
    auth: FakeAuthRepository(signedIn: true),
    wallets: FakeWalletRepository(initial: [testWallet(isPrimary: true)]),
    categories: FakeCategoryRepository(initial: [testCategory()]),
    scans: scans,
    size: size,
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the mark stands out from the page', (tester) async {
    await start(tester);
    final box = tester.widget<DecoratedBox>(
      find
          .ancestor(of: find.text(mark), matching: find.byType(DecoratedBox))
          .first,
    );
    expect(
      (box.decoration as ShapeDecoration).color,
      isNot(AppColors.light.canvas),
    );
  });

  testWidgets('a reload of the demo starts at Beranda, whatever the address', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = Routes.riwayat;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

    String firstAddress({required bool inDemo}) {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(signedIn: true),
          ),
          walletRepositoryProvider.overrideWithValue(FakeWalletRepository()),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository(),
          ),
          if (inDemo) demoModeProvider.overrideWithValue(demo),
        ],
      );
      addTearDown(container.dispose);
      return container
          .read(routerProvider)
          .routeInformationProvider
          .value
          .uri
          .path;
    }

    expect(firstAddress(inDemo: true), Routes.home);
    expect(firstAddress(inDemo: false), Routes.riwayat);
  });

  testWidgets('Beranda in the demo says so and links to the code', (
    tester,
  ) async {
    await start(tester);
    expect(
      tester.getBottomLeft(find.text(mark)).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('total-balance'))).dy),
    );
    expect(find.text(closing), findsOneWidget);
    expect(find.textContaining('Masuk sebagai'), findsNothing);
    await tap(tester, find.text(link));
    expect(opened, 1);
  });

  testWidgets('the account menu in the demo, also on an iPhone', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await start(tester);
      await tap(tester, find.byTooltip('Akun'));
      expect(find.text('Ekspor CSV'), findsOneWidget);
      expect(find.text('Keluar'), findsNothing);
      // The first one is on Beranda, under the menu.
      expect(find.text(link), findsNWidgets(2));
      await tap(tester, find.text(link).last);
      expect(opened, 1);
      expect(find.text('Ekspor CSV'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Scan in the demo offers the three samples', (tester) async {
    await start(tester);
    await tap(tester, find.text('Scan'));
    for (final title in samples) {
      expect(find.text(title), findsOneWidget);
      expect(find.text('Keterangan $title'), findsOneWidget);
    }
    expect(find.text(explanation), findsOneWidget);
    expect(find.text('Foto struk atau bukti'), findsNothing);
    expect(find.text('Pilih dari galeri'), findsNothing);
    expect(find.textContaining('layanan AI'), findsNothing);
  });

  testWidgets('a sample opens like a photo, with its own words', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('Scan'));
    scans.hold = Completer();
    await tester.tap(find.text('Bukti QRIS'));
    await tester.pump();
    expect(find.text('Membuka hasil contoh…'), findsOneWidget);
    expect(find.text('Membaca foto…'), findsNothing);
    expect(identical(scans.lastPhoto, demo.samples.last.photo), isTrue);
    scans.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Periksa struk'), findsOneWidget);
  });

  testWidgets('each sample is one button for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await start(tester);
    await tap(tester, find.text('Scan'));
    expect(
      tester.getSemantics(find.text('Struk minimarket')),
      isSemantics(
        label: 'Struk minimarket\nKeterangan Struk minimarket',
        isButton: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('the mouse can drag in the demo only', (tester) async {
    MaterialApp app() => tester.widget(find.byType(MaterialApp));
    await start(tester);
    expect(
      app().scrollBehavior!.dragDevices,
      contains(PointerDeviceKind.mouse),
    );
    // Another key, so that nothing of the demo is left.
    await tester.pumpWidget(const SizedBox());
    await start(tester, inDemo: false);
    expect(app().scrollBehavior, isNull);
  });

  testWidgets('200% text on 320 dp overflows nowhere', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // Tall, so that everything is drawn without scrolling.
    await start(tester, size: const Size(320, 2400));
    expect(tester.takeException(), isNull);
    expect(find.text(closing), findsOneWidget);
    // Too wide for one line together, so the link is under the mark.
    expect(
      tester.getTopLeft(find.text(link)).dy,
      greaterThan(tester.getBottomLeft(find.text(mark)).dy),
    );
    await tap(tester, find.text('Scan'));
    expect(find.text(samples.last), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the real app shows nothing of it', (tester) async {
    await start(tester, inDemo: false);
    expect(find.text(mark), findsNothing);
    expect(find.text(link), findsNothing);
    expect(find.text(closing), findsNothing);
    expect(find.text('Masuk sebagai pemilik@contoh.id'), findsOneWidget);

    await tap(tester, find.byTooltip('Akun'));
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.text(link), findsNothing);
    await tester.tapAt(const Offset(10, 900));
    await tester.pumpAndSettle();

    await tap(tester, find.text('Scan'));
    expect(find.text('Foto struk atau bukti'), findsOneWidget);
    expect(find.text('Pilih dari galeri'), findsOneWidget);
    expect(find.text(explanation), findsNothing);
  });
}
