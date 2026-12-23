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

/// A wallet in a list card: kind icon, name, caption and balance. The balance
/// sits at the end, or under the caption when a word of the name or caption
/// would not fit beside it.
class WalletRow extends StatelessWidget {
  const WalletRow({super.key, required this.wallet, this.onTap, this.menu});

  final Wallet wallet;

  /// Makes the content and the amount one button.
  final VoidCallback? onTap;

  /// Shown after the amount, as its own button for TalkBack.
  final Widget? menu;

  static const _iconSize = 40.0;
  static const _gap = 14.0;

  static const _starSize = 14.0;
  static const _starGap = 4.0;
  static const _primaryLabel = 'Dompet utama';
  static TextStyle get _nameStyle => AppTypography.rowTitle;

  /// The width of the widest word of [text], as a [Text] in [style] draws it.
  static double _widestWord(
    BuildContext context,
    String text,
    TextStyle style,
  ) {
    var drawn = DefaultTextStyle.of(context).style.merge(style);
    if (MediaQuery.boldTextOf(context)) {
      drawn = drawn.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      text: TextSpan(text: text, style: drawn),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final width = painter.minIntrinsicWidth;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final caption = AppTypography.caption.copyWith(color: colors.ink2);

    final amount = formatRupiah(wallet.balance);

    Widget content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, menu == null ? 16 : 0, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final column =
                constraints.maxWidth -
                _iconSize -
                2 * _gap -
                TrailingAmount.widthOf(context, amount);
            // A word wider than the name column would break inside: the
            // amount then goes under the caption instead.
            final captionWidth = wallet.isPrimary
                ? _starSize +
                      _starGap +
                      _widestWord(context, _primaryLabel, caption)
                : _widestWord(context, wallet.kind.label, caption);
            final stacked =
                column < _widestWord(context, wallet.name, _nameStyle) ||
                column < captionWidth;
            return Row(
              spacing: _gap,
              children: [
                SizedBox.square(
                  dimension: _iconSize,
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
                        style: _nameStyle.copyWith(color: colors.ink),
                      ),
                      if (wallet.isPrimary)
                        Row(
                          // The star stays on the first line if the text wraps.
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: _starGap,
                          children: [
                            SizedBox(
                              height: MediaQuery.textScalerOf(context)
                                  .scale(caption.fontSize! * caption.height!),
                              child: Icon(
                                Icons.star_rounded,
                                key: Key('primary-star-${wallet.id}'),
                                size: _starSize,
                                color: colors.ink2,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                _primaryLabel,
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
                      if (stacked)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            amount,
                            maxLines: 1,
                            style: TrailingAmount.styleOf(
                              context,
                              color: colors.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (!stacked) TrailingAmount(amount, color: colors.ink),
              ],
            );
          },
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
