import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../auth/application/current_user.dart';
import '../../wallets/application/wallets_controller.dart';
import '../data/transaction_repository.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';

/// The month shown in Riwayat. Starts at the current one for every user.
final historyMonthProvider = NotifierProvider<HistoryMonth, DateTime>(
  HistoryMonth.new,
);

class HistoryMonth extends Notifier<DateTime> {
  @override
  DateTime build() {
    ref.watch(currentUserIdProvider);
    return monthOf(ref.watch(clockProvider)());
  }

  void move(int delta) => state = addMonths(state, delta);

  void select(DateTime month) => state = DateTime(month.year, month.month);
}

/// The transactions of one month, newest first. Each month has its own state,
/// so a month that is still loading never shows the rows of another one.
final monthTransactionsProvider = FutureProvider.autoDispose
    .family<List<Transaction>, DateTime>((ref, month) {
      final repository = ref.watch(transactionRepositoryProvider);
      if (ref.watch(currentUserIdProvider) == null) return const [];
      final (:from, :to) = monthRange(month);
      return repository.listBetween(from, to);
    });

/// The month travels with its total, so a label can never name another month.
typedef MonthExpense = ({DateTime month, int total});

/// Total spending of the current month.
final monthExpenseProvider = FutureProvider.autoDispose<MonthExpense>((
  ref,
) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final month = monthOf(ref.watch(clockProvider)());
  if (ref.watch(currentUserIdProvider) == null) return (month: month, total: 0);
  final (:from, :to) = monthRange(month);
  return (month: month, total: await repository.expenseTotalBetween(from, to));
});

final transactionActionsProvider = Provider<TransactionActions>(
  TransactionActions._,
);

/// Every write to a transaction. Balances, the month total and Riwayat are up
/// to date when a write completes.
class TransactionActions {
  const TransactionActions._(this._ref);

  final Ref _ref;

  /// Retry with the same [id]: see [TransactionRepository.create].
  Future<void> create(String id, TransactionDraft draft) =>
      _write((repository) => repository.create(id, draft));

  Future<void> edit(String id, TransactionDraft draft) =>
      _write((repository) => repository.update(id, draft));

  Future<void> delete(String id) =>
      _write((repository) => repository.delete(id));

  /// Reloads everything shown. Throws `AppFailure` and keeps the old data when
  /// there is no connection.
  Future<void> refresh() async {
    await _ref.read(walletsProvider.notifier).reload();
    await _reloadTransactions();
  }

  Future<void> _write(Future<void> Function(TransactionRepository) write) =>
      runAndReload(() => write(_ref.read(transactionRepositoryProvider)));

  /// Runs [write], also one of another feature that adds a transaction, then
  /// reloads what is shown.
  Future<void> runAndReload(Future<void> Function() write) async {
    // A rejected write reloads nothing: without internet that would replace the
    // form, and everything typed in it, with the "Gagal memuat data" screen.
    await write();
    _ref.invalidate(walletsProvider);
    await Future.wait([
      _settled(_ref.read(walletsProvider.future)),
      _reloadTransactions(),
    ]);
  }

  Future<void> _reloadTransactions() async {
    _ref
      ..invalidate(monthExpenseProvider)
      ..invalidate(monthTransactionsProvider);
    final month = _ref.read(historyMonthProvider);
    await Future.wait([
      _settled(_ref.read(monthExpenseProvider.future)),
      _settled(_ref.read(monthTransactionsProvider(month).future)),
    ]);
  }

  /// Waits without failing, and not for long: the write is saved, and a failed
  /// or slow reload stays in its provider for the screen to show.
  Future<void> _settled(Future<Object?> future) =>
      future.timeout(const Duration(seconds: 10)).then((_) {}, onError: (_) {});
}
