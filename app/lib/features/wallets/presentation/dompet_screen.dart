import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/money.dart';
import '../../../core/widgets/content_width.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/trailing_amount.dart';
import '../application/wallets_controller.dart';
import '../domain/wallet.dart';
import 'wallet_name.dart';

/// The wallets with their balances; archived ones are folded away.
class DompetScreen extends ConsumerWidget {
  const DompetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallets = sortedWallets(ref.watch(walletsProvider).value ?? const []);
    final archived = wallets.where((w) => w.archived).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Dompet')),
      floatingActionButton: FloatingActionButton.extended(
        // Every tab stays alive, so the shared default tag would clash.
        heroTag: null,
        onPressed: () => context.push(Routes.dompetBaru),
        icon: const Icon(Icons.add),
        label: const Text('Dompet baru'),
      ),
      body: ContentWidth(
        child: ListView(
          // Keeps the last row clear of the floating button.
          padding: EdgeInsets.only(
            bottom: 88 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            for (final wallet in wallets)
              if (!wallet.archived) _WalletTile(wallet),
            if (archived.isNotEmpty)
              ExpansionTile(
                title: Text('Diarsipkan (${archived.length})'),
                children: [for (final wallet in archived) _WalletTile(wallet)],
              ),
          ],
        ),
      ),
    );
  }
}

enum _WalletAction {
  makePrimary('Jadikan dompet utama'),
  archive('Arsipkan'),
  restore('Pulihkan'),
  delete('Hapus');

  const _WalletAction(this.label);
  final String label;
}

class _WalletTile extends ConsumerWidget {
  const _WalletTile(this.wallet);

  final Wallet wallet;

  IconData get _icon => switch (wallet.kind) {
    WalletKind.bank => Icons.account_balance,
    WalletKind.ewallet => Icons.account_balance_wallet,
    WalletKind.cash => Icons.payments,
    WalletKind.other => Icons.savings,
  };

  List<_WalletAction> get _actions => wallet.archived
      ? const [_WalletAction.restore, _WalletAction.delete]
      : [
          if (!wallet.isPrimary) _WalletAction.makePrimary,
          _WalletAction.archive,
          _WalletAction.delete,
        ];

  Future<void> _run(BuildContext context, WidgetRef ref, _WalletAction action) {
    final controller = ref.read(walletsProvider.notifier);
    Future<void> archive() => controller.setArchived(wallet.id, true);

    return switch (action) {
      _WalletAction.makePrimary => runOrExplain(
        context,
        () => controller.setPrimary(wallet.id),
      ),
      _WalletAction.archive => runOrExplain(context, archive),
      _WalletAction.restore => runOrExplain(
        context,
        () => controller.setArchived(wallet.id, false),
      ),
      _WalletAction.delete => confirmDelete(
        context,
        title: 'Hapus dompet?',
        message: 'Dompet "${wallet.name}" akan dihapus.',
        inUseMessage: 'Dompet ini sudah dipakai transaksi. Arsipkan saja?',
        delete: () => controller.delete(wallet.id),
        archive: archive,
      ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: Icon(_icon),
      title: WalletName(wallet),
      subtitle: Text(wallet.kind.label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TrailingAmount(formatRupiah(wallet.balance)),
          PopupMenuButton<_WalletAction>(
            key: Key('wallet-menu-${wallet.id}'),
            onSelected: (action) => _run(context, ref, action),
            itemBuilder: (context) => [
              for (final action in _actions)
                PopupMenuItem(value: action, child: Text(action.label)),
            ],
          ),
        ],
      ),
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      onTap: () => context.push(Routes.dompetUbah(wallet.id)),
    );
  }
}
