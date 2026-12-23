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
  });

  final TextEditingController controller;

  /// The floating label; always at the top when [borderless].
  final String label;
  final ValueChanged<String>? onChanged;

  /// For inside a [FieldBox]: no border, no fill, compact, tabular figures.
  final bool borderless;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [RupiahInputFormatter()],
      style: borderless ? AppTypography.money(AppTypography.body) : null,
      decoration: borderless
          ? cellFieldDecoration(
              labelText: label,
              hintText: '0',
              prefixText: 'Rp',
              isDense: true,
              contentPadding: fieldBoxPadding,
              floatingLabelBehavior: FloatingLabelBehavior.always,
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
