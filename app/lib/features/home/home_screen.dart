import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/setup_status.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/trailing_amount.dart';
import '../auth/data/auth_repository.dart';
import '../auth/presentation/sign_out_button.dart';
import '../transactions/application/transactions.dart';
import '../wallets/application/wallets_controller.dart';
import '../wallets/domain/wallet.dart';
import '../wallets/presentation/wallet_name.dart';
import 'scan_gate.dart';

/// "Beranda": balances, this month's spending, and the ways to record more.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(authRepositoryProvider).currentEmail;
    final status = ref.watch(setupStatusProvider).value;
    final wallets = sortedWallets(
      (ref.watch(walletsProvider).value ?? const []).where((w) => !w.archived),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: const [SignOutButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Every tab stays alive, so the shared default tag would clash.
        heroTag: null,
        onPressed: () => context.push(Routes.transaksiBaru),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: ContentWidth(
        child: RefreshIndicator(
          onRefresh: () => runOrExplain(
            context,
            ref.read(transactionActionsProvider).refresh,
          ),
          child: ListView(
            // A page shorter than the screen can be pulled too.
            physics: const AlwaysScrollableScrollPhysics(),
            // Keeps the last row clear of the floating button.
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              88 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _BalanceCard(wallets),
              const SizedBox(height: 8),
              const _MonthExpenseCard(),
              const SizedBox(height: 24),
              if (status != null) Center(child: ScanGate(status: status)),
              const SizedBox(height: 24),
              Text(
                'Masuk sebagai ${email ?? '-'}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard(this.wallets);

  final List<Wallet> wallets;

  @override
  Widget build(BuildContext context) {
    final total = wallets.fold(0, (sum, wallet) => sum + wallet.balance);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total saldo'),
                _BigAmount(total, textKey: const Key('total-balance')),
              ],
            ),
          ),
          const Divider(height: 1),
          for (final wallet in wallets)
            ListTile(
              title: WalletName(wallet),
              trailing: TrailingAmount(formatRupiah(wallet.balance)),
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
    final loaded = ref.watch(monthExpenseProvider);
    final expense = loaded.value;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pengeluaran bulan ini'),
            if (loaded.hasError && !loaded.isLoading)
              Row(
                spacing: 8,
                children: [
                  const Flexible(child: Text('Gagal memuat')),
                  TextButton(
                    onPressed: () => ref.invalidate(monthExpenseProvider),
                    child: const Text('Coba lagi'),
                  ),
                ],
              )
            else if (expense == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              )
            else ...[
              _BigAmount(expense.total, textKey: const Key('month-expense')),
              Text(
                formatMonth(expense.month),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shrinks to fit on one line.
class _BigAmount extends StatelessWidget {
  const _BigAmount(this.amount, {required this.textKey});

  final int amount;
  final Key textKey;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        formatRupiah(amount),
        key: textKey,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
    );
  }
}
