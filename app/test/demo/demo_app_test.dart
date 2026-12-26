import 'dart:convert';

import 'package:danasense/core/widgets/trailing_amount.dart';
import 'package:danasense/demo/demo_app.dart';
import 'package:danasense/features/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_file_saver.dart';
import '../helpers/real_font.dart';

/// The demo as a visitor uses it, on 26 December 2026.
void main() {
  late FakeFileSaver files;
  late int opened;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    await loadAppFont();
  });

  Future<void> start(WidgetTester tester) async {
    // Tall, so that a whole month of Riwayat is drawn.
    tester.view.physicalSize = const Size(400, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    files = FakeFileSaver();
    opened = 0;
    // Drawing the sample pictures needs real time.
    final app = await tester.runAsync(
      () => buildDemoApp(
        clock: () => DateTime(2026, 12, 26, 20),
        files: files,
        openSource: () => opened++,
        scanDelay: Duration.zero,
      ),
    );
    await tester.pumpWidget(app!);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text));

  Future<void> tab(WidgetTester tester, String name) =>
      tap(tester, find.byKey(ValueKey('tab-$name')));

  /// The digits of [text] as rupiah.
  int rupiah(String text) => int.parse(text.replaceAll(RegExp('[^0-9]'), ''));

  /// What the rows of Riwayat say was spent.
  int spentInRiwayat(WidgetTester tester) => tester
      .widgetList<TrailingAmount>(find.byType(TrailingAmount))
      .map((amount) => amount.text)
      .where((text) => text.startsWith(RegExp('[-−]')))
      .fold(0, (sum, text) => sum + rupiah(text));

  Finder riwayatRow(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byWidgetPredicate(
      (widget) => '${widget.key}'.contains('transaction-'),
    ),
  );

  testWidgets('opens on Beranda with the data of the plan', (tester) async {
    await start(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Demo, data contoh'), findsOneWidget);
    expect(find.text('Rp9.157.200'), findsOneWidget);
    expect(find.text('Rp4.412.200'), findsOneWidget);
    await tapText(tester, 'Lihat kode di GitHub');
    expect(opened, 1);
  });

  testWidgets('Beranda, Riwayat and Laporan agree on this month', (
    tester,
  ) async {
    await start(tester);

    Future<void> expectEverywhere(int total, String text) async {
      expect(find.text(text), findsOneWidget, reason: 'Beranda');
      await tab(tester, 'Riwayat');
      expect(spentInRiwayat(tester), total, reason: 'Riwayat');
      await tab(tester, 'Beranda');
      await tap(tester, find.byKey(const Key('month-expense')));
      await tapText(tester, 'Grafik');
      expect(find.text(text), findsAtLeast(1), reason: 'Laporan');
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
    }

    await expectEverywhere(4412200, 'Rp4.412.200');

    await tapText(tester, 'Tambah');
    await tester.enterText(find.byKey(const Key('line-amount-0')), '45000');
    await tap(tester, find.byKey(const Key('line-category-0')));
    await tapText(tester, 'Jajan & kopi');
    await tapText(tester, 'Simpan');
    await expectEverywhere(4457200, 'Rp4.457.200');
    expect(find.text('Rp9.112.200'), findsOneWidget);
  });

  testWidgets('the receipt sample is checked, saved and in Riwayat', (
    tester,
  ) async {
    await start(tester);
    await tapText(tester, 'Scan');
    await tapText(tester, 'Struk minimarket');
    expect(find.text('Periksa struk'), findsOneWidget);
    await tapText(tester, 'Kategori untuk semua barang');
    await tapText(tester, 'Belanja dapur');
    await tapText(tester, 'Simpan');
    expect(find.text('Transaksi disimpan'), findsOneWidget);
    expect(find.text('Rp8.959.176'), findsOneWidget);

    await tab(tester, 'Riwayat');
    // Newest first, so this is the one that was just scanned.
    expect(
      find.descendant(
        of: riwayatRow('Swalayan Contoh').first,
        matching: find.textContaining('Rp198.024'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'the BCA sample: Lain-lain is the fee category; opened again it is '
    'recorded',
    (tester) async {
      await start(tester);
      await tapText(tester, 'Scan');
      await tapText(tester, 'Bukti transfer BCA');
      expect(find.text('Periksa bukti'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('proof-fee')),
          matching: find.textContaining('Lain-lain'),
        ),
        findsOneWidget,
      );
      await tap(tester, find.byKey(const Key('proof-category')));
      await tapText(tester, 'Jajan & kopi');
      await tapText(tester, 'Simpan');
      expect(find.text('Rp8.879.700'), findsOneWidget);

      await tapText(tester, 'Scan');
      await tapText(tester, 'Bukti transfer BCA');
      expect(
        find.text('Bukti ini sudah tercatat. Cek di Riwayat.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Salin dari bulan lalu adds the budget of Hiburan', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('month-expense')));
    await tapText(tester, 'Salin dari bulan lalu');
    expect(find.text('Salin dari bulan lalu'), findsNothing);
    expect(find.textContaining('dari Rp200.000'), findsOneWidget);
  });

  testWidgets(
    'Ekspor CSV hands over danasense-2026-12-26.csv with every transaction',
    (tester) async {
      await start(tester);
      await tap(tester, find.byTooltip('Akun'));
      await tapText(tester, 'Ekspor CSV');
      final file = files.saved.single;
      expect(file.name, 'danasense-2026-12-26.csv');
      final lines = const LineSplitter().convert(utf8.decode(file.bytes));
      expect(lines.length, greaterThan(150));
      expect(lines.where((line) => line.contains('Gaji bulanan')).length, 6);
    },
  );
}
