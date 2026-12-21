import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../choice_field.dart';
import '../glass/glass_menu.dart';
import 'solid_surface.dart';

/// A filter chip that opens a glass menu. Same contract as [ChoiceField]: a
/// value that is not among [choices] counts as nothing chosen (the chip shows
/// [label]), and without choices the chip is disabled.
class FilterMenuChip<T extends Object> extends StatelessWidget {
  const FilterMenuChip({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
    required this.active,
  });

  final String label;
  final T? value;
  final List<Choice<T>> choices;
  final ValueChanged<T> onChanged;

  /// A filter is applied: the chip is drawn as the selected pill.
  final bool active;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    final picked = await showGlassMenu<T>(
      context,
      anchor: anchor,
      items: [
        for (final choice in choices)
          GlassMenuItem<T>(
            value: choice.value,
            label: choice.label,
            trailing: choice.trailing,
            depth: choice.depth,
            selected: choice.value == value,
          ),
      ],
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = choices.isNotEmpty;
    Choice<T>? chosen;
    for (final choice in choices) {
      if (choice.value == value) chosen = choice;
    }
    final text = chosen?.label ?? label;
    final textColor = !enabled
        ? colors.ink3
        : active
        ? colors.onSelected
        : colors.ink;

    return Semantics(
      button: true,
      label: label,
      value: chosen?.label,
      enabled: enabled,
      excludeSemantics: true,
      onTap: enabled ? () => _open(context) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => _open(context) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: SolidSurface(
                shape: const StadiumBorder(),
                borderColor: colors.chipBorder,
                color: active ? colors.selected : colors.card,
                bordered: !active,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.chip.copyWith(color: textColor),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: active ? colors.onSelected : colors.ink2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
