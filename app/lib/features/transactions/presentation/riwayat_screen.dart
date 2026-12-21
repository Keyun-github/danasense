import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/solid/filter_menu_chip.dart';
import '../../../core/widgets/solid/round_icon_button.dart';
import '../../../core/widgets/solid/solid_surface.dart';
import '../../../core/widgets/solid/grouped_section.dart';
import '../../../core/widgets/glass/large_title_scaffold.dart';
import '../../../core/widgets/trailing_amount.dart';
import '../../categories/application/categories_controller.dart';
import '../../categories/presentation/category_style.dart';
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

    return LargeTitleScaffold(
      // Another month or filter starts at the top again.
      key: ValueKey((month, filter.walletId, filter.categoryId)),
      title: 'Riwayat',
      actions: [
        RoundIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Tambah transaksi',
          onPressed: () => context.push(Routes.transaksiBaru),
        ),
      ],
      slivers: [
        SliverToBoxAdapter(child: _MonthPicker(month)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              spacing: 8,
              children: [
                Flexible(child: _walletFilter(wallets, filter)),
                Flexible(child: _categoryFilter(categories, filter)),
              ],
            ),
          ),
        ),
        ..._content(month, filter, wallets, categories),
      ],
    );
  }

  /// Ids are never empty, so the empty one can stand for "all".
  static const _all = '';

  Widget _walletFilter(List<Wallet> wallets, HistoryFilter filter) =>
      FilterMenuChip<String>(
        key: const Key('filter-wallet'),
        label: 'Dompet',
        active: filter.walletId != null,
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
      FilterMenuChip<String>(
        key: const Key('filter-category'),
        label: 'Kategori',
        active: filter.categoryId != null,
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

  List<Widget> _content(
    DateTime month,
    HistoryFilter filter,
    List<Wallet> wallets,
    List<Category> categories,
  ) {
    final loaded = ref.watch(monthTransactionsProvider(month));
    if (loaded.hasError && !loaded.isLoading) {
      return [
        SliverToBoxAdapter(
          child: _Message(
            AppFailure.from(loaded.error!).message,
            action: 'Coba lagi',
            onPressed: () => ref.invalidate(monthTransactionsProvider(month)),
          ),
        ),
      ];
    }
    final all = loaded.value;
    if (all == null) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (all.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _Message('Belum ada transaksi di ${formatMonth(month)}.'),
        ),
      ];
    }
    final days = groupByDay(filterTransactions(all, filter, categories));
    if (days.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _Message(
            'Tidak ada transaksi yang cocok dengan filter.',
            action: 'Hapus filter',
            onPressed: () => setState(() => _filter = const HistoryFilter()),
          ),
        ),
      ];
    }

    final today = ref.watch(clockProvider)();
    return [
      SliverList.builder(
        itemCount: days.length,
        itemBuilder: (context, index) {
          final (:day, :items) = days[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  formatDay(day, today: today),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              GroupedSection(
                separatorIndent: 66,
                children: [
                  for (final t in items)
                    _TransactionTile(
                      t,
                      wallets: wallets,
                      categories: categories,
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ];
  }
}

class _MonthPicker extends ConsumerWidget {
  const _MonthPicker(this.month);

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void move(int delta) => ref.read(historyMonthProvider.notifier).move(delta);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: SolidSurface(
          shape: const StadiumBorder(),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Bulan sebelumnya',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => move(-1),
              ),
              Expanded(
                child: Text(
                  formatMonth(month),
                  textAlign: TextAlign.center,
                  style: AppTypography.rowTitle.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => move(1),
              ),
            ],
          ),
        ),
      ),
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
    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (:title, :subtitle, :amount, :wallet) = describeTransaction(
      transaction,
      wallets: wallets,
      categories: categories,
    );

    final ids = {for (final line in transaction.lines) line.categoryId};
    final Category? category = ids.length == 1
        ? categories.where((c) => c.id == ids.first).firstOrNull
        : null;
    final IconData icon;
    final Color glyph;
    final Color fill;
    if (transaction.type == TransactionType.transfer) {
      icon = Icons.swap_horiz_rounded;
      glyph = colors.ink2;
      fill = colors.well;
    } else if (category == null) {
      icon = Icons.category_outlined;
      glyph = colors.ink2;
      fill = colors.well;
    } else {
      icon = categoryIcon(category.icon);
      glyph = categoryColor(category.color, colors.ink2);
      fill = glyph.withValues(alpha: dark ? 0.22 : 0.14);
    }

    // Not a ListTile: its trailing slot is capped at 56 dp, which clips an
    // amount with a wallet caption at large text sizes.
    return MergeSemantics(
      key: ValueKey('transaction-${transaction.id}'),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push(Routes.transaksiUbah(transaction.id)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: fill,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 20, color: glyph),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.rowTitle.copyWith(
                            color: colors.ink,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: colors.ink2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TrailingAmount(
                          amount,
                          color: switch (transaction.type) {
                            TransactionType.expense => colors.ink,
                            TransactionType.income => colors.income,
                            TransactionType.transfer => colors.ink2,
                          },
                        ),
                        if (wallet != null)
                          Text(
                            wallet,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: AppTypography.caption.copyWith(
                              color: colors.ink2,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        spacing: 16,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge!
                .copyWith(color: AppColors.of(context).ink2),
          ),
          if (action != null)
            OutlinedButton(onPressed: onPressed, child: Text(action!)),
        ],
      ),
    );
  }
}
