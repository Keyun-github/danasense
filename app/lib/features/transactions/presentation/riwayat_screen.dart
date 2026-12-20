import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/content_width.dart';
import '../../../core/widgets/trailing_amount.dart';
import '../../categories/application/categories_controller.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_tree.dart';
import '../../wallets/application/wallets_controller.dart';
import '../../wallets/domain/wallet.dart';
import '../application/transactions.dart';
import '../domain/history.dart';
import '../domain/transaction.dart';

/// The transactions of one month by day, filtered by wallet and category.
class RiwayatScreen extends ConsumerStatefulWidget {
  const RiwayatScreen({super.key});

  @override
  ConsumerState<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends ConsumerState<RiwayatScreen> {
  HistoryFilter _filter = const HistoryFilter();

  @override
  Widget build(BuildContext context) {
    final wallets = sortedWallets(ref.watch(walletsProvider).value ?? const []);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    // A chosen wallet or category may have been deleted in another tab.
    final filter = HistoryFilter(
      walletId: wallets.any((w) => w.id == _filter.walletId)
          ? _filter.walletId
          : null,
      categoryId: categories.any((c) => c.id == _filter.categoryId)
          ? _filter.categoryId
          : null,
    );
    final month = ref.watch(historyMonthProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      floatingActionButton: FloatingActionButton.extended(
        // Every tab stays alive, so the shared default tag would clash.
        heroTag: null,
        onPressed: () => context.push(Routes.transaksiBaru),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: ContentWidth(
        child: Column(
          children: [
            _MonthPicker(month),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(child: _walletFilter(wallets, filter)),
                  Expanded(child: _categoryFilter(categories, filter)),
                ],
              ),
            ),
            Expanded(child: _list(month, filter, wallets, categories)),
          ],
        ),
      ),
    );
  }

  /// Ids are never empty, so the empty one can stand for "all".
  static const _all = '';

  Widget _walletFilter(List<Wallet> wallets, HistoryFilter filter) =>
      ChoiceField<String>(
        key: const Key('filter-wallet'),
        label: 'Dompet',
        value: filter.walletId ?? _all,
        choices: [
          const Choice(_all, 'Semua dompet'),
          for (final wallet in wallets)
            Choice(
              wallet.id,
              wallet.archived ? '${wallet.name} (diarsipkan)' : wallet.name,
            ),
        ],
        onChanged: (id) => setState(
          () => _filter = HistoryFilter(
            walletId: id == _all ? null : id,
            categoryId: filter.categoryId,
          ),
        ),
      );

  Widget _categoryFilter(List<Category> categories, HistoryFilter filter) =>
      ChoiceField<String>(
        key: const Key('filter-category'),
        label: 'Kategori',
        value: filter.categoryId ?? _all,
        choices: [
          const Choice(_all, 'Semua kategori'),
          for (final type in CategoryType.values) ...[
            for (final row in activeTree(categories, type))
              Choice(row.category.id, row.category.name, depth: row.depth),
            for (final category in archivedOf(categories, type))
              Choice(category.id, '${category.name} (diarsipkan)'),
          ],
        ],
        onChanged: (id) => setState(
          () => _filter = HistoryFilter(
            walletId: filter.walletId,
            categoryId: id == _all ? null : id,
          ),
        ),
      );

  Widget _list(
    DateTime month,
    HistoryFilter filter,
    List<Wallet> wallets,
    List<Category> categories,
  ) {
    final loaded = ref.watch(monthTransactionsProvider(month));
    if (loaded.hasError && !loaded.isLoading) {
      return _Message(
        AppFailure.from(loaded.error!).message,
        action: 'Coba lagi',
        onPressed: () => ref.invalidate(monthTransactionsProvider(month)),
      );
    }
    final all = loaded.value;
    if (all == null) return const Center(child: CircularProgressIndicator());
    if (all.isEmpty) {
      return _Message('Belum ada transaksi di ${formatMonth(month)}.');
    }
    final days = groupByDay(filterTransactions(all, filter, categories));
    if (days.isEmpty) {
      return _Message(
        'Tidak ada transaksi yang cocok dengan filter.',
        action: 'Hapus filter',
        onPressed: () => setState(() => _filter = const HistoryFilter()),
      );
    }

    final today = ref.watch(clockProvider)();
    final rows = <Object>[
      for (final (:day, :items) in days) ...[day, ...items],
    ];
    return ListView.builder(
      // Another month or filter starts at the top again.
      key: ValueKey((month, filter.walletId, filter.categoryId)),
      // Keeps the last row clear of the floating button.
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: rows.length,
      itemBuilder: (context, index) => switch (rows[index]) {
        final Transaction t => _TransactionTile(
          t,
          wallets: wallets,
          categories: categories,
        ),
        final day => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            formatDay(day as DateTime, today: today),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      },
    );
  }
}

class _MonthPicker extends ConsumerWidget {
  const _MonthPicker(this.month);

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void move(int delta) => ref.read(historyMonthProvider.notifier).move(delta);
    return Row(
      children: [
        IconButton(
          tooltip: 'Bulan sebelumnya',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => move(-1),
        ),
        Expanded(
          child: Text(
            formatMonth(month),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Bulan berikutnya',
          icon: const Icon(Icons.chevron_right),
          onPressed: () => move(1),
        ),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile(
    this.transaction, {
    required this.wallets,
    required this.categories,
  });

  final Transaction transaction;
  final List<Wallet> wallets;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final (:title, :subtitle, :amount) = describeTransaction(
      transaction,
      wallets: wallets,
      categories: categories,
    );
    return ListTile(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: TrailingAmount(
        amount,
        color: switch (transaction.type) {
          TransactionType.expense => Theme.of(context).colorScheme.error,
          TransactionType.income => const Color(0xFF2E7D32),
          TransactionType.transfer => null,
        },
      ),
      onTap: () => context.push(Routes.transaksiUbah(transaction.id)),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.action, this.onPressed});

  final String text;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        spacing: 16,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (action != null)
            OutlinedButton(onPressed: onPressed, child: Text(action!)),
        ],
      ),
    );
  }
}
