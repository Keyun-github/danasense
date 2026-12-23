import 'dart:math' as math;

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

  /// The most of the screen's width an amount takes.
  static const _maxWidthFraction = 0.4;

  static TextStyle styleOf(BuildContext context, {Color? color}) =>
      AppTypography.money(AppTypography.rowAmount)
          .copyWith(color: color ?? AppColors.of(context).ink);

  /// How wide this widget draws [text], for rows that must decide whether it
  /// still fits beside the rest.
  static double widthOf(BuildContext context, String text) {
    var drawn = DefaultTextStyle.of(context).style.merge(styleOf(context));
    if (MediaQuery.boldTextOf(context)) {
      drawn = drawn.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      text: TextSpan(text: text, style: drawn),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return math.min(
      width,
      MediaQuery.sizeOf(context).width * _maxWidthFraction,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * _maxWidthFraction,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, style: styleOf(context, color: color)),
      ),
    );
  }
}
