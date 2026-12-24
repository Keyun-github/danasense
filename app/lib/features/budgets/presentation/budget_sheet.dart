import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/edit_sheet.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/rupiah_field.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../reports/domain/month_report.dart';
import '../application/budget_actions.dart';
import '../domain/budget.dart';

/// Sets, changes or deletes the budget of one category in [month].
Future<void> editBudget(BuildContext context, BudgetRow row, DateTime month) =>
    openEditSheet<void>(context, _BudgetSheet(row, month));

class _BudgetSheet extends ConsumerStatefulWidget {
  const _BudgetSheet(this.row, this.month);

  final BudgetRow row;
  final DateTime month;

  @override
  ConsumerState<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends ConsumerState<_BudgetSheet> {
  late final _field = TextEditingController(
    text: amountText(widget.row.amount),
  );

  /// A save or delete is running, so another one must not start.
  bool _busy = false;
  String? _error;
  final _errorKey = GlobalKey();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// 0 while nothing usable is typed.
  int get _amount => parseRupiah(_field.text) ?? 0;

  Budget get _budget => Budget(
    categoryId: widget.row.category.id,
    month: widget.month,
    amount: _amount,
  );

  Future<void> _save() async {
    // Reads the field again: it can be newer than the last build.
    if (_amount == 0) return;
    await _run((actions) => actions.save(_budget), 'Budget disimpan');
  }

  Future<void> _delete() async {
    final confirmed = await confirm(
      context,
      title: 'Hapus budget?',
      message: 'Pengeluaran di kategori ini tidak ikut terhapus.',
      action: 'Hapus',
    );
    if (!confirmed || !mounted) return;
    await _run((actions) => actions.delete(_budget), 'Budget dihapus');
  }

  /// Says [done] even when the user already went back. Then there is nothing
  /// left to close.
  Future<void> _run(
    Future<void> Function(BudgetActions) write,
    String done,
  ) async {
    // A second tap can arrive before the disabled button is drawn.
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    void say(String message) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    try {
      await write(ref.read(budgetActionsProvider));
    } on AppFailure catch (failure) {
      if (!mounted) {
        say(failure.message);
        return;
      }
      setState(() {
        _busy = false;
        _error = failure.message;
      });
      revealAfterBuild(_errorKey);
      return;
    }
    say(done);
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final BudgetRow(:category, :amount, :spent, :previousSpent) = widget.row;
    return SheetPage(
      title: 'Budget ${category.name}',
      onSave: _amount > 0 && !_busy ? _save : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (_error case final error?)
            Semantics(
              key: _errorKey,
              liveRegion: true,
              child: Text(
                error,
                key: const Key('budget-error'),
                style: AppTypography.body.copyWith(color: colors.danger),
              ),
            ),
          EditFields(
            note: 'Hanya untuk ${formatMonth(widget.month)}.',
            children: [
              FieldBox(
                child: RupiahField(
                  key: const Key('budget-field'),
                  controller: _field,
                  label: 'Budget',
                  borderless: true,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          FormCell(
            children: [
              for (final (month, amount) in [
                (widget.month, spent),
                (addMonths(widget.month, -1), previousSpent),
              ])
                _SpentRow(month, amount),
            ],
          ),
          if (amount != null)
            TextButton(
              onPressed: _busy ? null : _delete,
              style: TextButton.styleFrom(foregroundColor: colors.danger),
              child: const Text('Hapus budget'),
            ),
        ],
      ),
    );
  }
}

/// What was spent in one month, with the amount in a column of its own.
class _SpentRow extends StatelessWidget {
  const _SpentRow(this.month, this.amount);

  final DateTime month;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        // The amount goes under its month when both do not fit on one line.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              'Terpakai di ${formatMonth(month)}',
              style: AppTypography.body.copyWith(color: colors.ink2),
            ),
            Text(
              formatRupiah(amount),
              style: AppTypography.money(AppTypography.body)
                  .copyWith(color: colors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
