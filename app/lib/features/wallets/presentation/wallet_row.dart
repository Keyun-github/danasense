import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/trailing_amount.dart';
import '../domain/wallet.dart';

IconData walletKindIcon(WalletKind kind) => switch (kind) {
  WalletKind.bank => Icons.account_balance_outlined,
  WalletKind.ewallet => Icons.account_balance_wallet_outlined,
  WalletKind.cash => Icons.payments_outlined,
  WalletKind.other => Icons.wallet_outlined,
};

/// A wallet in a list card: kind icon, name, caption and balance.
class WalletRow extends StatelessWidget {
  const WalletRow({super.key, required this.wallet, this.onTap, this.menu});

  final Wallet wallet;

  /// Makes the content and the amount one button.
  final VoidCallback? onTap;

  /// Shown after the amount, as its own button for TalkBack.
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final caption = AppTypography.caption.copyWith(color: colors.ink2);

    Widget content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, menu == null ? 16 : 0, 12),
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
                  walletKindIcon(wallet.kind),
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.rowTitle.copyWith(color: colors.ink),
                  ),
                  if (wallet.isPrimary)
                    Row(
                      // The star stays on the first line if the text wraps.
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        SizedBox(
                          height: MediaQuery.textScalerOf(context)
                              .scale(caption.fontSize! * caption.height!),
                          child: Icon(
                            Icons.star_rounded,
                            key: Key('primary-star-${wallet.id}'),
                            size: 14,
                            color: colors.ink2,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            'Dompet utama',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: caption,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      wallet.kind.label,
                      maxLines: 2,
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

    if (onTap != null) {
      content = MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(onTap: onTap, child: content),
        ),
      );
    }
    if (menu == null) return content;
    return Padding(
      // The menu button's own inset makes up the rest of the 16 dp.
      padding: const EdgeInsets.only(right: 4),
      child: Row(
        spacing: 4,
        children: [
          Expanded(child: content),
          menu!,
        ],
      ),
    );
  }
}
