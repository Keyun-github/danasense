import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/glass_menu.dart';
import '../../../core/widgets/glass/large_title_scaffold.dart';
import '../../../core/widgets/solid/archived_section.dart';
import '../../../core/widgets/solid/grouped_section.dart';
import '../../../core/widgets/solid/round_icon_button.dart';
import '../application/wallets_controller.dart';
import '../domain/wallet.dart';
import 'wallet_row.dart';

/// Separators start under the wallet name, past the icon.
const _separatorIndent = 70.0;

/// The wallets with their balances; archived ones are folded away.
class DompetScreen extends ConsumerWidget {
  const DompetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallets = sortedWallets(ref.watch(walletsProvider).value ?? const []);
    final active = wallets.where((w) => !w.archived).toList();
    final archived = wallets.where((w) => w.archived).toList();
    final total = active.fold(0, (sum, w) => sum + w.balance);
    final colors = AppColors.of(context);

    Widget row(Wallet wallet) => WalletRow(
      wallet: wallet,
      onTap: () => context.push(Routes.dompetUbah(wallet.id)),
      menu: _WalletMenuButton(wallet),
    );

    return LargeTitleScaffold(
      title: 'Dompet',
      actions: [
        RoundIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Dompet baru',
          onPressed: () => context.push(Routes.dompetBaru),
        ),
      ],
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          // One box, so the archive stays open when scrolled out of view.
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Total ${formatRupiah(total)} di ${active.length} dompet',
                  key: const Key('wallets-total'),
                  style: AppTypography.money(AppTypography.body)
                      .copyWith(color: colors.ink2),
                ),
                const SizedBox(height: 16),
                GroupedSection(
                  margin: EdgeInsets.zero,
                  separatorIndent: _separatorIndent,
                  children: [for (final wallet in active) row(wallet)],
                ),
                if (archived.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ArchivedSection(
                    count: archived.length,
                    separatorIndent: _separatorIndent,
                    children: [for (final wallet in archived) row(wallet)],
                  ),
                ],
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Saldo dihitung dari saldo awal, lalu ditambah semua '
                    'transaksi sejak tanggal saldo awal.',
                    style: AppTypography.caption.copyWith(color: colors.ink2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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

/// The "⋯" button of a wallet row and the glass menu it opens.
class _WalletMenuButton extends ConsumerWidget {
  const _WalletMenuButton(this.wallet);

  final Wallet wallet;

  List<_WalletAction> get _actions => wallet.archived
      ? const [_WalletAction.restore, _WalletAction.delete]
      : [
          if (!wallet.isPrimary) _WalletAction.makePrimary,
          _WalletAction.archive,
          _WalletAction.delete,
        ];

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final box = context.findRenderObject()! as RenderBox;
    final action = await showGlassMenu<_WalletAction>(
      context,
      anchor: box.localToGlobal(Offset.zero) & box.size,
      header: _MenuHeader(wallet),
      items: [
        for (final action in _actions)
          GlassMenuItem(
            value: action,
            label: action.label,
            destructive: action == _WalletAction.delete,
          ),
      ],
    );
    if (action == null || !context.mounted) return;
    await _run(context, ref, action);
  }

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
    return IconButton(
      key: Key('wallet-menu-${wallet.id}'),
      tooltip: MaterialLocalizations.of(context).showMenuTooltip,
      icon: const Icon(Icons.more_horiz_rounded, size: 22),
      color: AppColors.of(context).ink2,
      onPressed: () => _open(context, ref),
    );
  }
}

class _MenuHeader extends StatelessWidget {
  const _MenuHeader(this.wallet);

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wallet.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.rowTitle.copyWith(color: colors.ink),
          ),
          // Shrinks a huge balance instead of breaking it across lines.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatRupiah(wallet.balance),
              style: AppTypography.money(AppTypography.caption)
                  .copyWith(color: colors.ink2),
            ),
          ),
        ],
      ),
    );
  }
}
