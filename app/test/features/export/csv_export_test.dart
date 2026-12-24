import 'dart:async';
import 'dart:convert';

import 'package:danasense/core/clock.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/categories/data/category_repository.dart';
import 'package:danasense/features/export/application/csv_export.dart';
import 'package:danasense/features/export/data/file_saver.dart';
import 'package:danasense/features/transactions/data/transaction_repository.dart';
import 'package:danasense/features/wallets/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_file_saver.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';

void main() {
  const offline = AppFailure('Tidak ada koneksi internet. Coba lagi.');

  late FakeAuthRepository auth;
  late FakeTransactionRepository transactions;
  late FakeCategoryRepository categories;
  late FakeFileSaver files;
  late CsvExport export;

  setUp(() {
    auth = FakeAuthRepository(signedIn: true);
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(id: 'baru'),
        testTransaction(id: 'lama', occurredAt: DateTime(2026, 11, 2, 8)),
      ],
    );
    categories = FakeCategoryRepository(initial: [testCategory(name: 'Makan')]);
    files = FakeFileSaver();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        transactionRepositoryProvider.overrideWithValue(transactions),
        categoryRepositoryProvider.overrideWithValue(categories),
        walletRepositoryProvider.overrideWithValue(
          FakeWalletRepository(initial: [testWallet()]),
        ),
        fileSaverProvider.overrideWithValue(files),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 19, 14, 5)),
      ],
    );
    addTearDown(container.dispose);
    export = container.read(csvExportProvider);
  });

  test('saves everything, oldest first', () async {
    expect(await export.run(), 2);
    final file = files.saved.single;
    expect(file.name, 'danasense-2026-12-19.csv');
    expect(file.bytes.take(3), [0xEF, 0xBB, 0xBF]);
    final rows = const LineSplitter().convert(utf8.decode(file.bytes));
    expect(rows, hasLength(3));
    expect(rows[1], endsWith(';lama'));
    expect(rows[2], endsWith(';baru'));
  });

  test('names are read after the transactions', () async {
    final reads = transactions.holdReads = Completer();
    final result = export.run();
    await pumpEventQueue();
    // Both were just made on another phone.
    await categories.createMany([testCategoryDraft(id: 'c9', name: 'Kado')]);
    transactions.stored = [
      testTransaction(lines: [testLine(categoryId: 'c9')]),
    ];
    reads.complete();
    expect(await result, 1);
    expect(utf8.decode(files.saved.single.bytes), contains(';Kado;'));
  });

  test('no transactions', () async {
    transactions.stored = [];
    expect(await export.run(), 0);
    expect(files.saved, isEmpty);
  });

  test('no place was picked', () async {
    files.picksPlace = false;
    expect(await export.run(), isNull);
  });

  group('signed out while reading', () {
    test('nothing is saved', () async {
      final reads = transactions.holdReads = Completer();
      final result = export.run();
      await pumpEventQueue();
      await auth.signOut();
      reads.complete();
      expect(await result, isNull);
      expect(files.saved, isEmpty);
    });

    test('nor when someone else signs in', () async {
      final reads = transactions.holdReads = Completer();
      final result = export.run();
      await pumpEventQueue();
      await auth.signOut();
      auth.userId = 'user-2';
      await auth.signInWithGoogle();
      reads.complete();
      expect(await result, isNull);
      expect(files.saved, isEmpty);
    });

    test('a read that fails because of it says nothing', () async {
      final reads = transactions.holdReads = Completer();
      final result = export.run();
      await pumpEventQueue();
      await auth.signOut();
      transactions.listError = offline;
      reads.complete();
      expect(await result, isNull);
    });
  });

  test('a failed read saves nothing', () async {
    transactions.listError = offline;
    await expectLater(export.run(), throwsA(offline));
    expect(files.saved, isEmpty);
  });

  test('a failed write is passed on', () async {
    files.failNext = offline;
    await expectLater(export.run(), throwsA(offline));
  });
}
