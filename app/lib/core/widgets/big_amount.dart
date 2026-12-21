import 'package:material_ui/material_ui.dart';

import '../money.dart';
import '../theme/app_typography.dart';

/// A large money amount on one line, scaled down to fit. "Rp" (and a minus) is
/// drawn smaller and dimmer than the digits; the plain text still equals
/// [formatRupiah], so the minus stays in front of "Rp".
class BigAmount extends StatelessWidget {
  const BigAmount(
    this.amount, {
    super.key,
    this.textKey,
    required this.style,
    required this.color,
    this.currencyColor,
    this.currencyStyle,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final int amount;
  final Key? textKey;
  final TextStyle style;
  final Color color;
  final Color? currencyColor;
  final TextStyle? currencyStyle;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final full = formatRupiah(amount);
    final split = full.indexOf('Rp') + 2;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text.rich(
        key: textKey,
        maxLines: 1,
        TextSpan(
          children: [
            TextSpan(
              text: full.substring(0, split),
              style: AppTypography.money(
                (currencyStyle ?? style).copyWith(
                  color: currencyColor ?? color,
                ),
              ),
            ),
            TextSpan(
              text: full.substring(split),
              style: AppTypography.money(style.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
