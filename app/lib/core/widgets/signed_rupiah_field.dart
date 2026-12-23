import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'rupiah_field.dart';
import 'solid/form_cell.dart';
import 'solid/solid_surface.dart';

/// A [RupiahField] whose amount may be below zero, for a row of a [FormCell].
/// Number keyboards often have no minus key, so the sign is a switch.
class SignedRupiahField extends StatelessWidget {
  const SignedRupiahField({
    super.key,
    required this.controller,
    required this.label,
    required this.negative,
    required this.onChanged,
  });

  /// Holds the digits; the sign is [negative].
  final TextEditingController controller;
  final String label;
  final bool negative;

  /// Called with the sign after every change, typing included.
  final void Function(bool negative) onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldBox(
          child: RupiahField(
            controller: controller,
            label: label,
            borderless: true,
            negative: negative,
            onChanged: (_) => onChanged(negative),
          ),
        ),
        Semantics(
          key: const Key('minus'),
          container: true,
          toggled: negative,
          label: 'Minus',
          excludeSemantics: true,
          onTap: () => onChanged(!negative),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(!negative),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: SolidSurface(
                shape: const StadiumBorder(),
                color: negative ? colors.selected : colors.card,
                borderColor: colors.chipBorder,
                bordered: !negative,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    'Minus',
                    style: AppTypography.chip.copyWith(
                      color: negative ? colors.onSelected : colors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
