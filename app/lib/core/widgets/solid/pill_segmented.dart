import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// A [SegmentedButton] inside a stadium track: the selected segment reads as a
/// pill sliding in the track. The theme colours the segments (Task 1).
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

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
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
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<T>(
              showSelectedIcon: false,
              segments: segments,
              selected: {selected},
              onSelectionChanged: (set) => onChanged(set.first),
            ),
          ),
        ),
      ),
    );
  }
}
