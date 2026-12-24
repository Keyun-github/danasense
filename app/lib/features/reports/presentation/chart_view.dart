import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/screen_message.dart';
import '../../../core/widgets/solid/grouped_section.dart';
import '../../../core/widgets/solid/solid_surface.dart';
import '../../categories/presentation/category_avatar.dart';
import '../domain/month_report.dart';

/// The shortest bar of an amount above 0, so that it never disappears.
const _minBar = 2.0;

String _monthKey(DateTime month) => toDbDate(month).substring(0, 7);

/// "Grafik" in Laporan, as a sliver: the spending of a month per category, and
/// the totals of the months up to it. Every bar starts at zero, and its length
/// is the only thing that carries the amount.
class ChartView extends StatefulWidget {
  const ChartView(this.report, {super.key});

  final MonthReport report;

  @override
  State<ChartView> createState() => _ChartViewState();
}

class _ChartViewState extends State<ChartView> {
  /// The categories that show their subs.
  final Set<String> _open = {};

  /// The month whose amount stands above the trend; null for the month of the
  /// report.
  DateTime? _tapped;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.list(
        children: [
          if (report.shares.isEmpty)
            ScreenMessage(
              'Belum ada pengeluaran di ${formatMonth(report.month)}.',
            )
          else ...[
            const _Heading('Pengeluaran per kategori'),
            _shares(report),
          ],
          if (report.trend.any((month) => month.total != 0)) ...[
            const _Heading('Tren $kTrendMonths bulan'),
            _Trend(
              report.trend,
              shown: _tapped ?? report.month,
              onTap: (month) =>
                  setState(() => _tapped = month == _tapped ? null : month),
            ),
          ],
        ],
      ),
    );
  }

  Widget _shares(MonthReport report) {
    // A sub is never larger than its parent, so all bars share one scale.
    final largest = report.shares.first.amount;
    _ShareRow row(CategoryShare share, {bool isSub = false}) {
      final id = share.category?.id;
      return _ShareRow(
        share,
        key: ValueKey(
          'share-${id ?? 'other'}${share.isDirect ? '-direct' : ''}',
        ),
        total: report.total,
        largest: largest,
        isSub: isSub,
        open: id != null && _open.contains(id),
        onTap: id == null || share.subs.isEmpty
            ? null
            : () => setState(
                () => _open.contains(id) ? _open.remove(id) : _open.add(id),
              ),
      );
    }

    return GroupedSection(
      margin: EdgeInsets.zero,
      separatorIndent: 70,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatRupiah(report.total),
                style: AppTypography.money(AppTypography.cardAmount)
                    .copyWith(color: AppColors.of(context).ink),
              ),
            ),
          ),
        ),
        for (final share in report.shares) ...[
          row(share),
          if (_open.contains(share.category?.id))
            for (final sub in share.subs) row(sub, isSub: true),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AppTypography.group.copyWith(color: AppColors.of(context).ink),
        ),
      ),
    );
  }
}

/// A category with its amount, its bar and its part of the month.
class _ShareRow extends StatelessWidget {
  const _ShareRow(
    this.share, {
    super.key,
    required this.total,
    required this.largest,
    required this.isSub,
    required this.open,
    required this.onTap,
  });

  final CategoryShare share;
  final int total;

  /// The amount of a full bar.
  final int largest;
  final bool isSub;
  final bool open;

  /// Shows or hides the subs; null when there are none.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final CategoryShare(:category, :amount) = share;
    final name = switch (category) {
      _ when share.isDirect => 'Tanpa sub-kategori',
      null => 'Kategori lain',
      final c => c.archived ? '${c.name} (diarsipkan)' : c.name,
    };
    final percent = percentLabel(amount, total);
    final id = '${category?.id ?? 'other'}${share.isDirect ? '-direct' : ''}';

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 14,
        children: [
          SizedBox.square(
            dimension: 40,
            child: Center(
              child: CategoryAvatar(
                icon: category?.icon,
                color: category?.color,
                size: isSub ? 28 : 40,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                // The amount goes under the name when both do not fit on one
                // line.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style:
                                (isSub
                                        ? AppTypography.menuItem
                                        : AppTypography.rowTitle)
                                    .copyWith(color: colors.ink),
                          ),
                        ),
                        if (onTap != null)
                          Icon(
                            open
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 20,
                            color: colors.ink2,
                          ),
                      ],
                    ),
                    // Shrinks before the amount would break in two.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatRupiah(amount),
                        style: AppTypography.money(AppTypography.rowAmount)
                            .copyWith(color: colors.ink),
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: _ShareBar(
                        amount / largest,
                        fillKey: ValueKey('share-bar-$id'),
                      ),
                    ),
                    // As wide in every row, so that the bars can be compared.
                    SizedBox(
                      width: MediaQuery.textScalerOf(context).scale(40),
                      child: Text(
                        percent,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        style: AppTypography.money(AppTypography.caption)
                            .copyWith(color: colors.ink2),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$name, ${formatRupiah(amount)}, $percent',
      button: onTap != null,
      expanded: onTap == null ? null : open,
      onTap: onTap,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// A flat bar: square where it starts, rounded where it ends.
class _ShareBar extends StatelessWidget {
  const _ShareBar(this.fraction, {required this.fillKey});

  final double fraction;
  final Key fillKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    const shape = BorderRadiusDirectional.horizontal(end: Radius.circular(4));
    return SizedBox(
      height: 8,
      child: LayoutBuilder(
        builder: (context, constraints) => DecoratedBox(
          decoration: BoxDecoration(color: colors.well, borderRadius: shape),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: math.max(_minBar, constraints.maxWidth * fraction),
              height: 8,
              child: DecoratedBox(
                key: fillKey,
                decoration: BoxDecoration(
                  color: colors.selected,
                  borderRadius: shape,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One bar per month, with the amount of [shown] above them.
class _Trend extends StatelessWidget {
  const _Trend(this.months, {required this.shown, required this.onTap});

  final List<MonthTotal> months;
  final DateTime shown;
  final ValueChanged<DateTime> onTap;

  static const _height = 120.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final highest = months.fold(0, (most, m) => math.max(most, m.total));
    final value = months.firstWhere((m) => m.month == shown);
    return SolidSurface(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${formatMonth(value.month)} · ${formatRupiah(value.total)}',
                  key: const Key('trend-value'),
                  style: AppTypography.money(AppTypography.rowTitle)
                      .copyWith(color: colors.ink),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (:month, :total) in months)
                  Expanded(
                    child: Semantics(
                      key: ValueKey('trend-${_monthKey(month)}'),
                      container: true,
                      excludeSemantics: true,
                      label: '${formatMonth(month)}, ${formatRupiah(total)}',
                      button: true,
                      selected: month == shown,
                      onTap: () => onTap(month),
                      child: InkWell(
                        onTap: () => onTap(month),
                        borderRadius: BorderRadius.circular(12),
                        child: _TrendColumn(
                          month: month,
                          height: total == 0
                              ? 0
                              : math.max(_minBar, _height * total / highest),
                          color: month == months.last.month
                              ? colors.selected
                              : highContrast
                              ? colors.ink2
                              : colors.ink3,
                          isShown: month == shown,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendColumn extends StatelessWidget {
  const _TrendColumn({
    required this.month,
    required this.height,
    required this.color,
    required this.isShown,
  });

  final DateTime month;
  final double height;
  final Color color;
  final bool isShown;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      children: [
        SizedBox(
          height: _Trend._height,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 24,
              height: height,
              child: DecoratedBox(
                key: ValueKey('trend-bar-${_monthKey(month)}'),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, color: colors.separator),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              shortMonthName(month.month),
              style: AppTypography.smallLabel.copyWith(
                color: isShown ? colors.ink : colors.ink2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
