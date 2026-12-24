import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_file_saver.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/real_font.dart';
import '../../helpers/theme_harness.dart';

/// The account menu and every message of the export on a narrow phone.
void main() {
  setUpAll(loadAppFont);

  for (final (scale, dark) in [(1.0, false), (2.0, false), (2.0, true)]) {
    testWidgets('320 dp, text $scale, ${dark ? 'dark' : 'light'}', (
      tester,
    ) async {
      useTextScale(tester, scale);
      if (dark) useDarkMode(tester);
      final transactions = FakeTransactionRepository(
        initial: [testTransaction()],
      );
      final files = FakeFileSaver();
      await pumpApp(
        tester,
        wallets: FakeWalletRepository(initial: [testWallet(isPrimary: true)]),
        categories: FakeCategoryRepository(initial: [testCategory()]),
        transactions: transactions,
        files: files,
        size: const Size(320, 640),
      );

      void expectWhole(String text) {
        expect(tester.takeException(), isNull, reason: text);
        final finder = find.text(text);
        final rect = tester.getRect(finder);
        expect(rect.left, greaterThanOrEqualTo(0), reason: text);
        expect(rect.right, lessThanOrEqualTo(320), reason: text);
        expect(rect.top, greaterThanOrEqualTo(0), reason: text);
        expect(rect.bottom, lessThanOrEqualTo(640), reason: text);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: finder, matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
      }

      Future<void> export() async {
        await tester.tap(find.byTooltip('Akun'));
        await tester.pumpAndSettle();
        expectWhole('Ekspor CSV');
        expectWhole('Keluar');
        await tester.tap(find.text('Ekspor CSV'));
        await tester.pumpAndSettle();
      }

      final reads = transactions.holdReads = Completer();
      await export();
      expectWhole('Menyiapkan CSV…');
      reads.complete();
      transactions.holdReads = null;
      await tester.pumpAndSettle();
      expectWhole('1 transaksi disimpan.');

      const failures = [
        'CSV gagal disimpan. Coba tempat lain.',
        'CSV gagal disimpan dan berkasnya belum lengkap. '
            'Hapus berkas itu, lalu coba lagi.',
        'Data berubah saat dibaca. Coba ekspor lagi.',
      ];
      for (final message in failures) {
        files.failNext = AppFailure(message);
        await export();
        expectWhole(message);
      }

      transactions.stored = [];
      await export();
      expectWhole('Belum ada transaksi untuk diekspor.');
    });
  }
}
