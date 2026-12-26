import 'dart:typed_data';

import 'package:danasense/core/dates.dart';
import 'package:danasense/demo/demo_reports.dart';
import 'package:danasense/demo/demo_scans.dart';
import 'package:danasense/demo/demo_seed.dart';
import 'package:danasense/demo/demo_store.dart';
import 'package:danasense/demo/demo_transactions.dart';
import 'package:danasense/demo/prepared_scans.dart';
import 'package:danasense/features/categories/domain/category_templates.dart';
import 'package:danasense/features/reports/domain/month_report.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/domain/transaction_draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<DateTime> sixMonths(DateTime month) => [
    for (var back = 5; back >= 0; back--) addMonths(month, -back),
  ];

  Future<MonthReport> report(DemoStore store, DateTime month) async =>
      MonthReport(
        month: month,
        expenses: await DemoReportRepository(store)
            .expensesByCategory(sixMonths(month)),
        budgets: [
          for (final budget in store.budgets.values)
            if (budget.month == month || budget.month == addMonths(month, -1))
              budget,
        ],
        categories: [...store.categories.values],
      );

  Map<String, int> balances(DemoStore store) => {
    for (final wallet in store.walletsWithBalance())
      wallet.name: wallet.balance,
  };

  List<String> namesOver(MonthReport report) => [
    for (final row in report.budgeted)
      if (row.spent > row.amount!) row.category.name,
  ];

  /// What the demo must show on any day.
  Future<void> expectPromises(DateTime now) async {
    final reason = 'on $now';
    final store = demoSeed(now);
    final transactions = [...store.transactions.values];
    final month = monthOf(now);
    final months = sixMonths(month);

    expect(
      transactions.where((t) => t.occurredAt.isAfter(now)),
      isEmpty,
      reason: reason,
    );
    expect(
      transactions
          .map((t) => t.occurredAt)
          .reduce((a, b) => a.isBefore(b) ? a : b)
          .isBefore(months.first),
      isFalse,
      reason: reason,
    );

    final wallets = store.walletsWithBalance();
    expect(wallets, hasLength(3), reason: reason);
    expect(
      [
        for (final wallet in wallets)
          if (wallet.isPrimary) wallet.name,
      ],
      ['BCA'],
      reason: reason,
    );
    for (final wallet in wallets) {
      expect(wallet.balance, greaterThan(0), reason: '${wallet.name} $reason');
    }

    expect(
      [
        for (final t in transactions)
          if (t.merchantOrParty == 'Gaji bulanan') dayOf(t.occurredAt),
      ],
      months,
      reason: reason,
    );
    expect(
      transactions.where(
        (t) =>
            t.type == TransactionType.expense &&
            dayOf(t.occurredAt) == dayOf(now),
      ),
      hasLength(greaterThanOrEqualTo(2)),
      reason: reason,
    );
    expect(transactions.where((t) => t.lines.length == 3), isNotEmpty);
    final fees = transactions.where((t) => t.relatedTransactionId != null);
    expect(fees, isNotEmpty, reason: reason);
    for (final fee in fees) {
      final transfer = store.transactions[fee.relatedTransactionId]!;
      expect(transfer.type, TransactionType.transfer);
      expect(transfer.occurredAt, fee.occurredAt);
    }

    final last = await report(store, addMonths(month, -1));
    expect(last.budgeted, hasLength(5), reason: reason);
    expect(namesOver(last), ['Belanja'], reason: reason);
    final current = await report(store, month);
    expect(current.budgeted, hasLength(4), reason: reason);
    expect(namesOver(current), isEmpty, reason: reason);
    expect(
      [
        for (final budget in current.copyable)
          store.categories[budget.categoryId]!.name,
      ],
      ['Hiburan'],
      reason: reason,
    );

    final samples = {
      for (final prepared in preparedScans(now)) Uint8List(1): prepared.scan,
    };
    final scans = DemoScanRepository(
      store,
      prepared: samples,
      delay: Duration.zero,
    );
    for (final photo in samples.keys) {
      expect((await scans.read(photo)).warnings, isEmpty, reason: reason);
    }

    final again = DemoStore(
      wallets: store.wallets.values,
      categories: store.categories.values,
    );
    final repository = DemoTransactionRepository(again);
    for (final t in transactions) {
      final isTransfer = t.type == TransactionType.transfer;
      await repository.create(
        t.id,
        TransactionDraft(
          type: t.type,
          walletId: t.walletId,
          toWalletId: t.toWalletId,
          occurredAt: t.occurredAt,
          transferAmount: isTransfer ? t.totalAmount : null,
          merchant: t.merchantOrParty ?? '',
          note: t.note ?? '',
          lines: [
            for (final line in t.lines)
              LineDraft(categoryId: line.categoryId, amount: line.amount),
          ],
        ),
      );
    }
    expect(balances(again), balances(store), reason: reason);
    expect((await report(again, month)).trend, current.trend, reason: reason);
  }

  for (final now in [
    DateTime(2026, 12, 1, 0, 5),
    DateTime(2026, 12, 15, 12),
    DateTime(2026, 12, 31, 23, 59),
    DateTime(2027, 1, 1, 9),
    DateTime(2027, 1, 31, 9),
    DateTime(2028, 2, 29, 12),
    DateTime(2028, 3, 1, 12),
  ]) {
    test('the promises hold on $now', () => expectPromises(now));
  }

  test('the promises hold on every day of 2028', () async {
    for (
      var day = DateTime(2028, 1, 1, 12);
      day.year == 2028;
      day = DateTime(2028, day.month, day.day + 1, 12)
    ) {
      await expectPromises(day);
    }
  });

  test('26 December 2026: the numbers of the plan', () async {
    final store = demoSeed(DateTime(2026, 12, 26, 20));
    expect(balances(store), {'BCA': 8488700, 'GoPay': 252500, 'Tunai': 416000});
    final december = await report(store, DateTime(2026, 12));
    expect(
      [for (final month in december.trend) month.total],
      [4146600, 4537500, 4506000, 4656200, 4954300, 4412200],
    );
  });

  test('right after midnight on the first', () {
    final now = DateTime(2027, 1, 1, 0, 5, 40);
    final today = [
      for (final t in demoSeed(now).transactions.values)
        if (dayOf(t.occurredAt) == DateTime(2027))
          (t.merchantOrParty, t.occurredAt),
    ];
    final at = DateTime(2027, 1, 1, 0, 5);
    expect(today, [
      ('Gaji bulanan', at),
      ('Kedai Kopi Contoh', at),
      ('Warung Bu Tini', at),
    ]);
  });

  test('the same day gives the same data', () {
    final (first, second) = (
      demoSeed(DateTime(2026, 12, 26, 20)),
      demoSeed(DateTime(2026, 12, 26, 20)),
    );
    expect(second.transactions, first.transactions);
    expect(second.wallets, first.wallets);
    expect(second.categories, first.categories);
    expect(second.budgets, first.budgets);
    expect(second.adminFeeCategoryId, first.adminFeeCategoryId);
  });

  test('a bank transfer looks like one that was scanned', () {
    final store = demoSeed(DateTime(2026, 12, 26, 20));
    final transfer = store.transactions.values.lastWhere(
      (t) => t.note == 'Isi saldo',
    );
    expect(
      (transfer.source, transfer.referenceNo, transfer.totalAmount),
      ('bca_transfer', 'CONTOH202612', 250000),
    );
    final fee = store.transactions.values.singleWhere(
      (t) => t.relatedTransactionId == transfer.id,
    );
    expect(
      (fee.source, fee.merchantOrParty, fee.totalAmount),
      ('bca_transfer', 'Biaya admin transfer', 1000),
    );
    expect(fee.lines.single.categoryId, store.adminFeeCategoryId);
    expect(store.categories[store.adminFeeCategoryId]!.name, 'Lain-lain');
  });

  test('all template categories are there', () {
    final categories = [...demoSeed(DateTime(2026, 12, 26)).categories.values];
    final expected = [
      for (final (index, template) in kCategoryTemplates.indexed) ...[
        (template, null, index),
        for (final (index, child) in template.children.indexed)
          (child, template.name, index),
      ],
    ];
    final names = {for (final c in categories) c.id: c.name};
    expect(
      [
        for (final c in categories)
          (c.name, c.type, c.icon, c.color, names[c.parentId], c.sortOrder),
      ],
      [
        for (final (t, parent, index) in expected)
          (t.name, t.type, t.icon, t.color, parent, index),
      ],
    );
    expect(categories.any((c) => c.archived), isFalse);
  });
}
