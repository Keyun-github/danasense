import 'package:material_ui/material_ui.dart';

import '../money.dart';
import '../theme/app_typography.dart';
import 'solid/form_cell.dart';

/// An amount in whole rupiah. Read it with [parseRupiah].
class RupiahField extends StatelessWidget {
  const RupiahField({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.borderless = false,
    this.textAlign = TextAlign.start,
  });

  final TextEditingController controller;

  /// The floating label, or the hint when [borderless].
  final String label;
  final ValueChanged<String>? onChanged;

  /// For inside a form cell: no border, no fill, compact, tabular figures.
  final bool borderless;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [RupiahInputFormatter()],
      textAlign: textAlign,
      style: borderless ? AppTypography.money(AppTypography.body) : null,
      decoration: borderless
          ? cellFieldDecoration(
              hintText: label,
              prefixText: 'Rp',
              isDense: true,
              // (plan) Keeps the field a 50-dp touch target.
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            )
          : InputDecoration(
              labelText: label,
              prefixText: 'Rp',
              border: const OutlineInputBorder(),
            ),
      onChanged: onChanged,
    );
  }
}
