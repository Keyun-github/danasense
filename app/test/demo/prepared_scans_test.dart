import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:danasense/demo/prepared_scans.dart';
import 'package:danasense/demo/sample_photo.dart';
import 'package:danasense/features/scan/domain/receipt_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers/real_font.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2026, 12, 26, 14, 5, 30);
  final [receipt, bca, qris] = preparedScans(now);

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    await loadAppFont();
  });

  test('the receipt adds up', () {
    final scan = receipt.scan;
    final items = scan.items.fold(0, (sum, item) => sum + item.amount);
    expect(items + scan.tax, 198024);
    expect(scan.total, 198024);
    final draft = ReceiptDraft.fromScan(scan, now: now, walletId: 'w1');
    expect(draft.difference, 0);
    expect(
      [for (final item in draft.items) item.quantityLabel],
      [null, null, '2 × 14.500', null],
    );
  });

  test('nothing is in the future or before today', () {
    List<DateTime?> times(DateTime now) => [
      for (final prepared in preparedScans(now)) prepared.scan.occurredAt,
    ];
    expect(times(now), [
      DateTime(2026, 12, 26, 13, 25),
      DateTime(2026, 12, 26, 13, 45),
      DateTime(2026, 12, 26, 14),
    ]);
    // Just after midnight: not yesterday, which is last year here.
    expect(times(DateTime(2027, 1, 1, 0, 3)), List.filled(3, DateTime(2027)));
  });

  test('every picture says CONTOH and what is read from it', () {
    final expected = {
      receipt: [
        'Swalayan Contoh',
        for (final item in receipt.scan.items) item.name,
        'Pajak',
        'Rp19.624',
        'Rp198.024',
        '26 Des 2026, 13.25',
      ],
      bca: [
        'Budi Santoso',
        'Bank Contoh',
        '••••1234',
        'Rp275.000',
        'Rp2.500',
        'Bayar arisan',
        'Berhasil',
        'CONTOH0001',
        '26 Des 2026, 13.45',
      ],
      qris: ['Kedai Contoh', 'Rp35.000', 'CONTOH0002', '26 Des 2026, 14.00'],
    };
    for (final MapEntry(key: prepared, value: texts) in expected.entries) {
      final rows = sampleRows(prepared.scan);
      expect(rows.first.left, 'CONTOH');
      expect([
        for (final row in rows) ...[row.left, row.right],
      ], containsAll(texts));
    }
  });

  test('a picture is a PNG, 720 wide', () async {
    for (final prepared in [receipt, bca, qris]) {
      final png = await drawSample(prepared.scan);
      expect(png.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final codec = await ui.instantiateImageCodec(png);
      final image = (await codec.getNextFrame()).image;
      expect(image.width, 720);
      expect(image.height, inInclusiveRange(920, 1400));
      final pixels = (await image.toByteData())!;
      expect(pixels.getUint32((2 * 720 + 2) * 4, Endian.big), 0xFFFFFFFF);
      expect(
        {
          for (var at = 0; at < pixels.lengthInBytes; at += 4)
            pixels.getUint32(at),
        }.length,
        greaterThan(10),
      );
    }
  });
}
