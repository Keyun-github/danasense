import 'package:danasense/core/errors.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/budgets/application/budget_actions.dart';
import 'package:danasense/features/budgets/data/budget_repository.dart';
import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:danasense/features/reports/application/report_data.dart';
import 'package:danasense/features/reports/data/report_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_budget_repository.dart';
import '../../helpers/fake_report_repository.dart';
import '../../helpers/fake_transaction_repository.dart';

void main() {
  const offline = AppFailure('Tidak ada koneksi internet. Coba lagi.');
  final december = DateTime(2026, 12);
  final january = DateTime(2027);
  final budget = Budget(categoryId: 'c1', month: december, amount: 100000);

  late FakeBudgetRepository budgets;
  late ProviderContainer container;

  setUp(() async {
    budgets = FakeBudgetRepository();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(signedIn: true),
        ),
        reportRepositoryProvider.overrideWithValue(
          FakeReportRepository(FakeTransactionRepository()),
        ),
        budgetRepositoryProvider.overrideWithValue(budgets),
      ],
    );
    addTearDown(container.dispose);
    for (final month in [december, january]) {
      container.listen(reportDataProvider(month), (_, _) {});
      await container.read(reportDataProvider(month).future);
    }
  });

  BudgetActions actions() => container.read(budgetActionsProvider);
  List<Budget>? loaded(DateTime month) =>
      container.read(reportDataProvider(month)).value?.budgets;

  test('the report has the budgets of its month and the one before', () async {
    final november = Budget(
      categoryId: 'c1',
      month: DateTime(2026, 11),
      amount: 1,
    );
    budgets.stored = [
      november,
      budget,
      Budget(categoryId: 'c1', month: DateTime(2026, 10), amount: 2),
    ];
    container.invalidate(reportDataProvider);
    final data = await container.read(reportDataProvider(december).future);
    expect(data.budgets, [november, budget]);
    expect(data.month, december);
  });

  test(
    'a write updates its month, and the next one that may copy it',
    () async {
      await actions().save(budget);
      await pumpEventQueue();
      expect(loaded(december), [budget]);
      expect(loaded(january), [budget]);

      final copy = Budget(categoryId: 'c1', month: january, amount: 100000);
      await actions().copy([copy]);
      expect(loaded(january), [budget, copy]);

      await actions().delete(budget);
      expect(loaded(december), isEmpty);
      expect(budgets.calls, [
        'save:c1:2026-12-01:100000',
        'copy:1',
        'delete:c1:2026-12-01',
      ]);
    },
  );

  test('a rejected write throws and keeps what is shown', () async {
    await actions().save(budget);
    budgets.failNext = offline;
    await expectLater(actions().delete(budget), throwsA(offline));
    await pumpEventQueue();
    expect(loaded(december), [budget]);
  });

  test('a failed reload does not turn a saved write into a failure', () async {
    budgets.listError = offline;
    await actions().save(budget);
    expect(budgets.stored, [budget]);
    expect(container.read(reportDataProvider(december)).error, offline);
  });
}
