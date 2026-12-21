import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../choice_field.dart';
import 'glass_menu.dart';
import '../solid/solid_surface.dart';

/// A filter chip that opens a glass menu. Same contract as [ChoiceField]: a
/// value that is not among [choices] counts as nothing chosen (the chip shows
/// [label]), and without choices the chip is disabled.
class GlassChoiceChip<T extends Object> extends StatelessWidget {
  const GlassChoiceChip({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<Choice<T>> choices;
  final ValueChanged<T> onChanged;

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
    final textColor = enabled ? colors.ink : colors.ink3;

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
            child: SizedBox(
              height: 44,
              child: SolidSurface(
                shape: const StadiumBorder(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.text,
                            fontSize: 15,
                            height: 20 / 15,
                            fontWeight: FontWeight.w500,
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: colors.ink2,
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
