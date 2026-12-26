import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

/// A [SegmentedButton] inside a stadium track, with the selected segment shown
/// as a pill sliding in the track (spec §6.5: track 48, pill 40, full radius).
///
/// [SegmentedButton] forces square segment shapes, so its segments are made
/// transparent here and the pill is painted behind them. The theme still sets
/// the segment text colours.
class PillSegmented<T extends Object> extends StatelessWidget {
  const PillSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<ButtonSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  static const _inset = 4.0;
  static const _transparent = Color(0x00000000);

  /// A label shrinks to fit its segment rather than wrap inside a word. The
  /// fixed height is one line: [SegmentedButton] sizes itself from intrinsic
  /// heights, which would still count the wrapped text.
  static Widget? _oneLine(Widget? label, TextScaler scaler) {
    if (label == null) return null;
    final style = AppTypography.segment;
    return SizedBox(
      height: scaler.scale(style.fontSize!) * style.height!,
      child: FittedBox(fit: BoxFit.scaleDown, child: label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final count = segments.length;
    final index = segments.indexWhere((segment) => segment.value == selected);
    // Align's x runs from -1 (first slot) to 1 (last slot); directional, so
    // the pill follows SegmentedButton's order in right-to-left text too.
    final x = count < 2 ? 0.0 : 2 * index.clamp(0, count - 1) / (count - 1) - 1;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: DecoratedBox(
        key: const ValueKey('pill-track'),
        decoration: ShapeDecoration(
          color: colors.segmentTrack,
          shape: StadiumBorder(
            side: highContrast
                ? BorderSide(color: colors.firmBorder)
                : BorderSide.none,
          ),
        ),
        // Horizontal inset only: the 48-dp padded segments set the track
        // height and keep their 48-dp touch target.
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _inset),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: _inset),
                  child: AnimatedAlign(
                    alignment: AlignmentDirectional(x, 0),
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child: FractionallySizedBox(
                      widthFactor: count == 0 ? 1 : 1 / count,
                      heightFactor: 1,
                      child: DecoratedBox(
                        key: const ValueKey('pill-indicator'),
                        decoration: ShapeDecoration(
                          color: colors.selected,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<T>(
                  showSelectedIcon: false,
                  segments: [
                    for (final segment in segments)
                      ButtonSegment(
                        value: segment.value,
                        icon: segment.icon,
                        tooltip: segment.tooltip,
                        enabled: segment.enabled,
                        label: _oneLine(segment.label, textScaler),
                      ),
                  ],
                  selected: {selected},
                  onSelectionChanged: (set) => onChanged(set.first),
                  style: ButtonStyle(
                    backgroundColor: const WidgetStatePropertyAll(_transparent),
                    side: const WidgetStatePropertyAll(BorderSide.none),
                    // A segment is square inside the control, so the hover
                    // colour would show at the corners of the pill.
                    overlayColor: WidgetStateProperty.resolveWith(
                      (states) =>
                          states.contains(WidgetState.selected) &&
                              states.contains(WidgetState.hovered)
                          ? _transparent
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
