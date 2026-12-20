import 'package:material_ui/material_ui.dart';

import '../dates.dart';

/// Asks for a date and time; null when the user cancels.
typedef DateTimePicker = Future<DateTime?> Function(
  BuildContext context,
  DateTime initial,
);

/// Shows a date and time; a tap opens a date picker, then a time picker.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.lastDate,
    required this.onChanged,
    this.helperText,
    this.errorText,
    this.pick,
  });

  final String label;
  final DateTime value;

  /// The latest day that can be picked.
  final DateTime lastDate;

  /// Gets the picked time, without seconds.
  final ValueChanged<DateTime> onChanged;
  final String? helperText;
  final String? errorText;

  /// Replaces the pickers in tests.
  final DateTimePicker? pick;

  Future<void> _pick(BuildContext context) async {
    final picked = await (pick ?? _pickDateThenTime)(context, value.toLocal());
    if (picked != null && context.mounted) onChanged(truncateToMinute(picked));
  }

  Future<DateTime?> _pickDateThenTime(
    BuildContext context,
    DateTime initial,
  ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(lastDate) ? lastDate : initial,
      firstDate: DateTime(2000),
      lastDate: lastDate,
    );
    if (date == null || !context.mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.edit_calendar),
          helperMaxLines: 4,
          helperText: helperText,
          errorText: errorText,
        ),
        child: Text(formatDateTime(value)),
      ),
    );
  }
}
