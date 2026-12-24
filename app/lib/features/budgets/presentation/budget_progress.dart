import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../reports/domain/month_report.dart';

/// How much of a budget is spent. Red and full when over; [BudgetStatus] says
/// the same in words, so screen readers skip the bar.
class BudgetBar extends StatelessWidget {
  const BudgetBar(this.progress, {super.key});

  final BudgetProgress progress;

  static const height = 8.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.segmentTrack,
            shape: StadiumBorder(
              side: highContrast
                  ? BorderSide(color: colors.firmBorder)
                  : BorderSide.none,
            ),
          ),
          child: FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: progress.fraction,
            child: DecoratedBox(
              key: const ValueKey('budget-bar-fill'),
              decoration: ShapeDecoration(
                color: progress.isOver ? colors.danger : colors.selected,
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Sisa Rp65.000", or an icon and "Lewat Rp5.000".
class BudgetStatus extends StatelessWidget {
  const BudgetStatus(this.progress, {super.key, this.style, this.long = false});

  final BudgetProgress progress;

  /// Defaults to a small label.
  final TextStyle? style;

  /// "Sisa budget …", for where nothing else says it is about a budget.
  final bool long;

  static String textOf(BudgetProgress progress, {bool long = false}) =>
      '${progress.isOver ? 'Lewat' : 'Sisa'}${long ? ' budget' : ''} '
      '${formatRupiah(progress.remaining.abs())}';

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = progress.isOver ? colors.danger : colors.ink;
    final style = AppTypography.money(this.style ?? AppTypography.smallLabel);
    // On one line: it shrinks before an amount would break in two.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (progress.isOver)
            Icon(
              Icons.error_outline_rounded,
              size: math.max(16, style.fontSize!),
              color: color,
            ),
          Text(
            textOf(progress, long: long),
            style: style.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
