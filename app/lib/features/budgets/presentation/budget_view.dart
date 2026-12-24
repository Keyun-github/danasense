import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/solid/grouped_section.dart';
import '../../../core/widgets/solid/solid_surface.dart';
import '../../categories/presentation/category_avatar.dart';
import '../../reports/domain/month_report.dart';
import 'budget_progress.dart';

String _spentOf(BudgetProgress progress) =>
    '${formatRupiah(progress.spent)} dari ${formatRupiah(progress.amount)}';

/// "Budget" in Laporan, as a sliver: the budgets of a month together, then
/// every parent category with or without one.
class BudgetView extends StatelessWidget {
  const BudgetView({
    super.key,
    required this.report,
    required this.onEdit,
    required this.onCopy,
  });

  final MonthReport report;
  final ValueChanged<BudgetRow> onEdit;

  /// Copies [MonthReport.copyable]; null while that is running.
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final MonthReport(:progress, :budgeted, :unbudgeted) = report;
    final title = AppTypography.group.copyWith(
      color: AppColors.of(context).ink,
    );
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.list(
        children: [
          if (progress != null) ...[
            const SizedBox(height: 16),
            _Summary(progress, key: const Key('budget-summary')),
          ],
          if (report.copyable.isNotEmpty) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('copy-budgets'),
              onPressed: onCopy,
              child: const Text('Salin dari bulan lalu'),
            ),
          ],
          if (budgeted.isNotEmpty) ...[
            const SizedBox(height: 12),
            _rows(budgeted),
          ],
          if (unbudgeted.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
              child: Semantics(
                header: true,
                child: Text(
                  progress == null
                      ? 'Belum ada budget untuk ${formatMonth(report.month)}.'
                      : 'Belum ada budget',
                  style: title,
                ),
              ),
            ),
            _rows(unbudgeted),
          ],
        ],
      ),
    );
  }

  Widget _rows(List<BudgetRow> rows) => GroupedSection(
    margin: EdgeInsets.zero,
    separatorIndent: 70,
    children: [
      for (final row in rows)
        _CategoryRow(
          row,
          key: ValueKey('budget-row-${row.category.id}'),
          onTap: row.canEdit ? () => onEdit(row) : null,
        ),
    ],
  );
}

class _Summary extends StatelessWidget {
  const _Summary(this.progress, {super.key});

  final BudgetProgress progress;

  @override
  Widget build(BuildContext context) {
    return SolidSurface(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BudgetStatus(progress, style: AppTypography.cardAmount),
            const SizedBox(height: 12),
            BudgetBar(progress),
            const SizedBox(height: 8),
            Text(
              'Terpakai ${_spentOf(progress)}',
              style: AppTypography.money(AppTypography.caption)
                  .copyWith(color: AppColors.of(context).ink2),
            ),
          ],
        ),
      ),
    );
  }
}

/// A category with its budget, or with its spending when it has none.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow(this.row, {super.key, required this.onTap});

  final BudgetRow row;

  /// Null for a row that is not a button.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final BudgetRow(:category, :progress, :spent) = row;
    final caption = AppTypography.money(AppTypography.caption)
        .copyWith(color: colors.ink2);
    final name = Text(
      category.archived ? '${category.name} (diarsipkan)' : category.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.rowTitle.copyWith(color: colors.ink),
    );
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 14,
          children: [
            CategoryAvatar(icon: category.icon, color: category.color),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: progress == null
                    ? [
                        name,
                        if (spent != 0)
                          // Shrinks before the amount would break in two.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              'Terpakai ${formatRupiah(spent)}',
                              style: caption,
                            ),
                          ),
                      ]
                    : [
                        // The status goes under the name when both do not fit
                        // on one line.
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [name, BudgetStatus(progress)],
                        ),
                        const SizedBox(height: 8),
                        BudgetBar(progress),
                        const SizedBox(height: 6),
                        Text(_spentOf(progress), style: caption),
                      ],
              ),
            ),
            if (progress == null && onTap != null)
              Icon(Icons.add_rounded, size: 20, color: colors.ink2),
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}
