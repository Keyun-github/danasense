import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/setup_status.dart';
import '../../core/clock.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/glass/large_title_scaffold.dart';
import '../../core/widgets/solid/grouped_section.dart';
import '../../core/widgets/solid/solid_surface.dart';
import '../../core/widgets/trailing_amount.dart';
import '../auth/data/auth_repository.dart';
import '../auth/presentation/account_button.dart';
import '../transactions/application/transactions.dart';
import '../wallets/application/wallets_controller.dart';
import '../wallets/domain/wallet.dart';
import 'balance_hero.dart';

/// "Beranda": balances, this month's spending, and the ways to record more.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(authRepositoryProvider).currentEmail;
    final status = ref.watch(setupStatusProvider).value;
    final now = ref.watch(clockProvider)();
    final wallets = sortedWallets(
      (ref.watch(walletsProvider).value ?? const []).where((w) => !w.archived),
    );
    final colors = AppColors.of(context);
    return LargeTitleScaffold(
      kicker: formatLongDay(now),
      title: 'Beranda',
      actions: const [AccountButton()],
      onRefresh: () =>
          runOrExplain(context, ref.read(transactionActionsProvider).refresh),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              BalanceHero(
                wallets: wallets,
                status: status,
                onAdd: () => context.push(Routes.transaksiBaru),
              ),
              const SizedBox(height: 12),
              const _MonthExpenseCard(),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Dompet',
                      style: AppTypography.section.copyWith(color: colors.ink),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go(Routes.dompet),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.ink2,
                      textStyle: AppTypography.smallButton,
                      minimumSize: const Size(48, 48),
                    ),
                    child: const Text('Kelola'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              GroupedSection(
                margin: EdgeInsets.zero,
                separatorIndent: 70,
                children: [for (final wallet in wallets) _WalletRow(wallet)],
              ),
              const SizedBox(height: 24),
              Text(
                'Masuk sebagai ${email ?? '-'}',
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(color: colors.ink2),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

IconData _kindIcon(WalletKind kind) => switch (kind) {
  WalletKind.bank => Icons.account_balance_outlined,
  WalletKind.ewallet => Icons.account_balance_wallet_outlined,
  WalletKind.cash => Icons.payments_outlined,
  WalletKind.other => Icons.wallet_outlined,
};

class _WalletRow extends StatelessWidget {
  const _WalletRow(this.wallet);

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final caption = AppTypography.caption.copyWith(color: colors.ink2);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 14,
          children: [
            SizedBox.square(
              dimension: 40,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: colors.well,
                  shape: const RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
                child: Icon(
                  _kindIcon(wallet.kind),
                  size: 20,
                  color: colors.ink,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wallet.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.rowTitle.copyWith(color: colors.ink),
                  ),
                  if (wallet.isPrimary)
                    Row(
                      spacing: 4,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          key: Key('primary-star-${wallet.id}'),
                          size: 14,
                          color: colors.ink2,
                        ),
                        Flexible(
                          child: Text(
                            'Dompet utama',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: caption,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      wallet.kind.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: caption,
                    ),
                ],
              ),
            ),
            TrailingAmount(formatRupiah(wallet.balance), color: colors.ink),
          ],
        ),
      ),
    );
  }
}

class _MonthExpenseCard extends ConsumerWidget {
  const _MonthExpenseCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final loaded = ref.watch(monthExpenseProvider);
    final expense = loaded.value;
    final failed = loaded.hasError && !loaded.isLoading;
    final label = Text(
      'Pengeluaran bulan ini',
      style: AppTypography.smallLabel.copyWith(color: colors.ink2),
    );

    Widget body;
    if (failed) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          Row(
            spacing: 8,
            children: [
              Flexible(
                child: Text(
                  'Gagal memuat',
                  style: AppTypography.body.copyWith(color: colors.ink),
                ),
              ),
              TextButton(
                onPressed: () => ref.invalidate(monthExpenseProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ],
      );
    } else if (expense == null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          ),
        ],
      );
    } else {
      body = Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label,
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    formatRupiah(expense.total),
                    key: const Key('month-expense'),
                    maxLines: 1,
                    style: AppTypography.money(AppTypography.cardAmount)
                        .copyWith(color: colors.ink),
                  ),
                ),
                Text(
                  formatMonth(expense.month),
                  style: AppTypography.caption.copyWith(color: colors.ink2),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.well,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 36,
              child: Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: colors.ink2,
              ),
            ),
          ),
        ],
      );
    }

    final card = SolidSurface(
      child: Padding(padding: const EdgeInsets.all(20), child: body),
    );
    if (expense == null || failed) return card;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          ref.read(historyMonthProvider.notifier).select(expense.month);
          context.go(Routes.riwayat);
        },
        child: card,
      ),
    );
  }
}
