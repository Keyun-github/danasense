import 'package:material_ui/material_ui.dart';

import '../money.dart';

/// An amount in whole rupiah. Read it with [parseRupiah].
class RupiahField extends StatelessWidget {
  const RupiahField({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [RupiahInputFormatter()],
      decoration: InputDecoration(
        labelText: label,
        prefixText: 'Rp',
        border: const OutlineInputBorder(),
      ),
      onChanged: onChanged,
    );
  }
}
