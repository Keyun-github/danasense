import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/demo_mode.dart';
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
import '../auth/data/auth_repository.dart';
import '../auth/presentation/account_button.dart';
import '../budgets/presentation/budget_progress.dart';
import '../categories/application/categories_controller.dart';
import '../reports/application/report_data.dart';
import '../reports/domain/month_report.dart';
import '../transactions/application/transactions.dart';
import '../wallets/application/wallets_controller.dart';
import '../wallets/domain/wallet.dart';
import '../wallets/presentation/wallet_row.dart';
import 'balance_hero.dart';

/// "Beranda": balances, this month's spending, and the ways to record more.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(demoModeProvider);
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
              if (demo != null) _DemoBar(onOpenSource: demo.openSource),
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
                children: [
                  for (final wallet in wallets) WalletRow(wallet: wallet),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                demo != null
                    ? 'Semua data di sini karangan. Muat ulang halaman untuk '
                          'mengembalikannya seperti awal.'
                    : 'Masuk sebagai ${email ?? '-'}',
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

/// Says that this is the web demo, and links to its code.
class _DemoBar extends StatelessWidget {
  const _DemoBar({required this.onOpenSource});

  final VoidCallback onOpenSource;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.segmentTrack,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                'Demo, data contoh',
                style: AppTypography.caption.copyWith(color: colors.ink),
              ),
            ),
          ),
          TextButton(
            onPressed: onOpenSource,
            style: TextButton.styleFrom(
              foregroundColor: colors.ink2,
              textStyle: AppTypography.smallButton,
              minimumSize: const Size(48, 48),
            ),
            child: const Text('Lihat kode di GitHub'),
          ),
        ],
      ),
    );
  }
}

class _MonthExpenseCard extends ConsumerWidget {
  const _MonthExpenseCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final month = ref.watch(currentMonthProvider);
    final loaded = ref.watch(reportDataProvider(month));
    final data = loaded.value;
    final report = data == null
        ? null
        : MonthReport(
            month: data.month,
            expenses: data.expenses,
            budgets: data.budgets,
            categories: ref.watch(categoriesProvider).value ?? const [],
          );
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
                onPressed: () => ref.invalidate(reportDataProvider(month)),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ],
      );
    } else if (report == null) {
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
      final total = Row(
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
                    formatRupiah(report.total),
                    key: const Key('month-expense'),
                    maxLines: 1,
                    style: AppTypography.money(AppTypography.cardAmount)
                        .copyWith(color: colors.ink),
                  ),
                ),
                Text(
                  formatMonth(report.month),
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
      body = switch (report.progress) {
        null => total,
        final progress => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            total,
            const SizedBox(height: 14),
            BudgetBar(progress, key: const Key('budget-bar')),
            const SizedBox(height: 8),
            BudgetStatus(progress, long: true),
          ],
        ),
      };
    }

    final card = SolidSurface(
      child: Padding(padding: const EdgeInsets.all(20), child: body),
    );
    if (report == null || failed) return card;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push(Routes.laporan),
        child: card,
      ),
    );
  }
}
