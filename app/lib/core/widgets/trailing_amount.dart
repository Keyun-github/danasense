import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// An amount at the end of a list row. Shrinks huge amounts and large fonts
/// instead of pushing the name out of the row.
class TrailingAmount extends StatelessWidget {
  const TrailingAmount(this.text, {super.key, this.color});

  final String text;

  /// Defaults to `ink` (spec §6.1: balances stay ink), so a ListTile's
  /// trailing slot cannot grey it out.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.4,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: AppTypography.money(AppTypography.rowAmount)
              .copyWith(color: color ?? AppColors.of(context).ink),
        ),
      ),
    );
  }
}
