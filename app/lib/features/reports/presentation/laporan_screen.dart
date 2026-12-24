import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/settled.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/large_title_scaffold.dart';
import '../../../core/widgets/month_strip.dart';
import '../../../core/widgets/screen_message.dart';
import '../../../core/widgets/solid/pill_segmented.dart';
import '../../../core/widgets/solid/round_icon_button.dart';
import '../../budgets/application/budget_actions.dart';
import '../../budgets/presentation/budget_sheet.dart';
import '../../budgets/presentation/budget_view.dart';
import '../../categories/application/categories_controller.dart';
import '../../transactions/application/transactions.dart';
import '../application/report_data.dart';
import '../domain/month_report.dart';
import 'chart_view.dart';

enum _View {
  budget('Budget'),
  chart('Grafik');

  const _View(this.label);

  final String label;
}

/// "Laporan": the budgets and the spending of one month.
class LaporanScreen extends ConsumerStatefulWidget {
  const LaporanScreen({super.key});

  @override
  ConsumerState<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends ConsumerState<LaporanScreen> {
  late DateTime _month = monthOf(ref.read(clockProvider)());

  _View _view = _View.budget;

  /// The budgets of the month before are being copied.
  bool _copying = false;

  Future<void> _refresh() => runOrExplain(context, () async {
    await ref.read(transactionActionsProvider).refresh();
    if (mounted) await settled(ref.read(reportDataProvider(_month).future));
  });

  Future<void> _copy(MonthReport report) async {
    // A second tap can arrive before the disabled button is drawn.
    if (_copying) return;
    final messenger = ScaffoldMessenger.of(context);
    final copyable = report.copyable;
    setState(() => _copying = true);
    await runOrExplain(context, () async {
      await ref.read(budgetActionsProvider).copy(copyable);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${copyable.length} budget disalin dari '
              '${formatMonth(addMonths(report.month, -1))}.',
            ),
          ),
        );
    });
    if (mounted) setState(() => _copying = false);
  }

  @override
  Widget build(BuildContext context) {
    return LargeTitleScaffold(
      // Another month starts at the top again.
      key: ValueKey(_month),
      title: 'Laporan',
      leading: RoundIconButton(
        icon: Icons.arrow_back_rounded,
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () =>
            context.canPop() ? context.pop() : context.go(Routes.home),
      ),
      namesRoute: true,
      onRefresh: _refresh,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: MonthStrip(
              selected: _month,
              current: monthOf(ref.watch(clockProvider)()),
              onSelected: (month) => setState(() => _month = month),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: PillSegmented<_View>(
              segments: [
                for (final view in _View.values)
                  ButtonSegment(value: view, label: Text(view.label)),
              ],
              selected: _view,
              onChanged: (view) => setState(() => _view = view),
            ),
          ),
        ),
        _content(),
      ],
    );
  }

  Widget _content() {
    final loaded = ref.watch(reportDataProvider(_month));
    if (loaded.hasError && !loaded.isLoading) {
      return SliverToBoxAdapter(
        child: ScreenMessage(
          AppFailure.from(loaded.error!).message,
          action: 'Coba lagi',
          onPressed: () => ref.invalidate(reportDataProvider(_month)),
        ),
      );
    }
    final data = loaded.value;
    if (data == null) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final report = MonthReport(
      month: data.month,
      expenses: data.expenses,
      budgets: data.budgets,
      categories: ref.watch(categoriesProvider).value ?? const [],
    );
    return switch (_view) {
      _View.budget => BudgetView(
        report: report,
        onEdit: (row) => editBudget(context, row, report.month),
        onCopy: _copying ? null : () => _copy(report),
      ),
      _View.chart => ChartView(report),
    };
  }
}
