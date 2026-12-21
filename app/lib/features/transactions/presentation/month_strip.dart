import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/solid/solid_surface.dart';

/// A horizontal strip of month chips from January 2000 to 12 months after
/// [current]. The selected month is kept in view.
class MonthStrip extends StatefulWidget {
  const MonthStrip({
    super.key,
    required this.selected,
    required this.current,
    required this.onSelected,
  });

  final DateTime selected;
  final DateTime current;
  final ValueChanged<DateTime> onSelected;

  @override
  State<MonthStrip> createState() => _MonthStripState();
}

class _MonthStripState extends State<MonthStrip> {
  static const _first = 2000;
  static const _chipWidth = 52.0;
  static const _extent = 60.0;
  static const _padding = 16.0;

  ScrollController? _controller;

  int _indexOf(DateTime month) => (month.year - _first) * 12 + month.month - 1;

  int get _count => _indexOf(addMonths(widget.current, 12)) + 1;

  @override
  void initState() {
    super.initState();
    _scheduleReveal();
  }

  @override
  void didUpdateWidget(MonthStrip old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _scheduleReveal();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _scheduleReveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  /// Moves the strip only when the selected chip is not fully in view, and
  /// only as far as needed: a chip cut or hidden on the left comes in at the
  /// left padding, one on the right goes to the right edge (as on open).
  void _reveal() {
    final controller = _controller;
    if (!mounted || controller == null || !controller.hasClients) return;
    final position = controller.position;
    // Remembered, so a rebuild of the screen restores this offset.
    final storage = position.context.storageContext;
    PageStorage.maybeOf(storage)?.writeState(storage, position.pixels);
    final index = _indexOf(widget.selected);
    final left = _padding + index * _extent;
    final right = left + _chipWidth;
    final offset = position.pixels;
    final viewport = position.viewportDimension;
    if (left >= offset && right <= offset + viewport) return;
    final target = left < offset ? left - _padding : _revealOffset(viewport);
    position.jumpTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  /// The offset that puts the selected chip at the right edge.
  double _revealOffset(double viewport) {
    final right = _padding + _indexOf(widget.selected) * _extent + _chipWidth;
    return right + _padding - viewport;
  }

  /// Opens at the selected month, so the first frame is already right.
  ScrollController _controllerFor(double viewport) {
    final end = _padding * 2 + _count * _extent - (_extent - _chipWidth);
    final max = math.max(0.0, end - viewport);
    return _controller ??= ScrollController(
      initialScrollOffset: _revealOffset(viewport).clamp(0.0, max),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final height = math.max(64.0, scaler.scale(14) + scaler.scale(20) + 20);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView.builder(
          key: const PageStorageKey('month-strip'),
          controller: _controllerFor(constraints.maxWidth),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: _padding),
          itemExtent: _extent,
          itemCount: _count,
          itemBuilder: (context, index) {
            final month = DateTime(_first, 1 + index);
            return Padding(
              padding: const EdgeInsets.only(right: _extent - _chipWidth),
              child: _MonthChip(
                month: month,
                selected: month == widget.selected,
                onTap: () => widget.onSelected(month),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MonthChip extends StatelessWidget {
  const _MonthChip({
    required this.month,
    required this.selected,
    required this.onTap,
  });

  final DateTime month;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    return Semantics(
      button: true,
      selected: selected,
      label: formatMonth(month),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: ValueKey('month-$key'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SolidSurface(
          shape: const StadiumBorder(),
          color: selected ? colors.selected : colors.card,
          bordered: !selected,
          borderColor: colors.chipBorder,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${month.year}',
                    style: AppTypography.monthYear.copyWith(
                      color: selected
                          ? colors.onSelectedSecondary
                          : colors.ink2,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    shortMonthName(month.month),
                    style: AppTypography.monthName.copyWith(
                      color: selected ? colors.onSelected : colors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
