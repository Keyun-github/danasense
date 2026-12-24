import 'dart:async';

import 'package:danasense/core/clock.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/budgets/data/budget_repository.dart';
import 'package:danasense/features/reports/application/report_data.dart';
import 'package:danasense/features/reports/data/report_repository.dart';
import 'package:danasense/features/transactions/application/transactions.dart';
import 'package:danasense/features/transactions/data/transaction_repository.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/domain/transaction_draft.dart';
import 'package:danasense/features/wallets/application/wallets_controller.dart';
import 'package:danasense/features/wallets/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_budget_repository.dart';
import '../../helpers/fake_report_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';

void main() {
  const offline = AppFailure('Tidak ada koneksi internet. Coba lagi.');
  final december = DateTime(2026, 12);
  final draft = TransactionDraft(
    type: TransactionType.expense,
    walletId: 'w1',
    occurredAt: DateTime(2026, 12, 19, 14, 5),
    lines: const [LineDraft(categoryId: 'c1', amount: 25000)],
  );

  late FakeAuthRepository auth;
  late FakeWalletRepository wallets;
  late FakeTransactionRepository transactions;
  late ProviderContainer container;

  Future<void> start() async {
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        walletRepositoryProvider.overrideWithValue(wallets),
        transactionRepositoryProvider.overrideWithValue(transactions),
        reportRepositoryProvider.overrideWithValue(
          FakeReportRepository(transactions),
        ),
        budgetRepositoryProvider.overrideWithValue(FakeBudgetRepository()),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 19, 14, 5)),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(walletsProvider, (_, _) {})
      ..listen(reportDataProvider(december), (_, _) {})
      ..listen(monthTransactionsProvider(december), (_, _) {});
    await container.read(walletsProvider.future);
    await container.read(reportDataProvider(december).future);
    await container.read(monthTransactionsProvider(december).future);
  }

  TransactionActions actions() => container.read(transactionActionsProvider);
  int balance() => container.read(walletsProvider).requireValue.single.balance;
  int? expense() => container
      .read(reportDataProvider(december))
      .value
      ?.expenses
      .where((e) => e.month == december)
      .fold<int>(0, (sum, e) => sum + e.amount);
  String listed() => [
    for (final t
        in container.read(monthTransactionsProvider(december)).value ??
            const <Transaction>[])
      t.id,
  ].join(',');

  setUp(() {
    auth = FakeAuthRepository(signedIn: true);
    wallets = FakeWalletRepository(
      initial: [testWallet(isPrimary: true, balance: 100000)],
    );
    transactions = FakeTransactionRepository();
  });

  test('a write updates balances, the month total and the list', () async {
    await start();
    wallets.setBalance('w1', 75000);
    await actions().create('t1', draft);
    expect((balance(), expense(), listed()), (75000, 25000, 't1'));

    wallets.setBalance('w1', 90000);
    await actions().edit(
      't1',
      draft.copyWith(lines: const [LineDraft(categoryId: 'c1', amount: 10000)]),
    );
    expect((balance(), expense()), (90000, 10000));

    wallets.setBalance('w1', 100000);
    await actions().delete('t1');
    expect((balance(), expense(), listed()), (100000, 0, ''));
    expect(transactions.calls, ['create:t1', 'update:t1', 'delete:t1']);
  });

  test('a rejected write throws and reloads nothing', () async {
    await start();
    final lists = wallets.listCalls;
    transactions.failNext = offline;
    await expectLater(actions().create('t1', draft), throwsA(offline));
    await pumpEventQueue();
    expect(wallets.listCalls, lists);
    expect(balance(), 100000);
  });

  test('a write of another feature reloads the same things', () async {
    await start();
    await actions().runAndReload(() async {
      wallets.setBalance('w1', 75000);
      transactions.stored = [testTransaction()];
    });
    expect((balance(), expense(), listed()), (75000, 25000, 't1'));

    final lists = wallets.listCalls;
    await expectLater(
      actions().runAndReload(() async => throw offline),
      throwsA(offline),
    );
    await pumpEventQueue();
    expect(wallets.listCalls, lists);
  });

  test('a failed reload does not turn a saved write into a failure', () async {
    await start();
    wallets.listError = offline;
    transactions
      ..expenseError = offline
      ..listError = offline;
    await actions().create('t1', draft);
    expect(transactions.stored.single.id, 't1');
    expect(container.read(walletsProvider).hasError, isTrue);
  });

  test('refresh reloads everything', () async {
    await start();
    wallets.setBalance('w1', 1);
    transactions.stored = [testTransaction()];
    await actions().refresh();
    expect((balance(), expense(), listed()), (1, 25000, 't1'));
  });

  test('refresh without internet throws and keeps the data', () async {
    transactions.stored = [testTransaction()];
    await start();
    wallets.listError = offline;
    transactions.expenseError = offline;
    await expectLater(actions().refresh(), throwsA(offline));
    await pumpEventQueue();
    expect(container.read(walletsProvider).hasError, isFalse);
    expect(container.read(reportDataProvider(december)).hasError, isFalse);
    expect((balance(), expense()), (100000, 25000));
  });

  test('the month total covers exactly the current month', () async {
    Transaction at(String id, DateTime time) =>
        testTransaction(id: id, occurredAt: time);
    transactions.stored = [
      at('before', DateTime(2026, 11, 30, 23, 59)),
      at('first', DateTime(2026, 12)),
      at('last', DateTime(2026, 12, 31, 23, 59)),
      at('after', DateTime(2027)),
    ];
    await start();
    expect(container.read(currentMonthProvider), december);
    expect(expense(), 50000);
    expect(listed(), 'last,first');
  });

  test('the next user never sees the previous one\'s data', () async {
    transactions.stored = [testTransaction()];
    await start();
    container.read(historyMonthProvider.notifier).move(-1);
    expect(container.read(historyMonthProvider), DateTime(2026, 11));

    await auth.signOut();
    await pumpEventQueue();
    auth.userId = 'user-2';
    transactions
      ..stored = []
      ..holdReads = Completer();
    await auth.signInWithGoogle();
    await pumpEventQueue();

    // Still loading for the second user.
    expect(expense() ?? 0, 0);
    expect(listed(), isEmpty);
    expect(container.read(historyMonthProvider), december);
  });

  test('a refresh that ends after signing out is dropped', () async {
    await start();
    final refreshing = container.read(walletsProvider.notifier).reload();
    await auth.signOut();
    await refreshing;
    expect(await container.read(walletsProvider.future), isEmpty);
  });
}
