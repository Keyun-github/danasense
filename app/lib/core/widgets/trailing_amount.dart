import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// The width of the widest word of [text], as a [Text] in [style] draws it.
double widestWord(BuildContext context, String text, TextStyle style) =>
    _measure(context, text, style, (painter) => painter.minIntrinsicWidth);

/// The width of [text] on one line, as a [Text] in [style] draws it.
double textWidth(BuildContext context, String text, TextStyle style) =>
    _measure(context, text, style, (painter) => painter.width);

double _measure(
  BuildContext context,
  String text,
  TextStyle style,
  double Function(TextPainter painter) read,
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
  final size = read(painter);
  painter.dispose();
  return size;
}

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
  static double widthOf(BuildContext context, String text) => math.min(
    textWidth(context, text, styleOf(context)),
    MediaQuery.sizeOf(context).width * _maxWidthFraction,
  );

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
