import 'package:material_ui/material_ui.dart';

import '../dates.dart';
import '../theme/app_typography.dart';

/// Asks for a date and time; null when the user cancels.
typedef DateTimePicker = Future<DateTime?> Function(
  BuildContext context,
  DateTime initial,
);

/// A picker row: [label] on the left, the date and time and a chevron on the
/// right. A tap opens a date picker, then a time picker. [errorText] replaces
/// [helperText] under the row.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.lastDate,
    required this.onChanged,
    this.helperText,
    this.errorText,
    this.onClosed,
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

  /// Called after the pickers close, whether a time was picked or not.
  final VoidCallback? onClosed;

  /// Replaces the pickers in tests.
  final DateTimePicker? pick;

  Future<void> _pick(BuildContext context) async {
    final picked = await (pick ?? _pickDateThenTime)(context, value.toLocal());
    if (!context.mounted) return;
    if (picked != null) onChanged(truncateToMinute(picked));
    onClosed?.call();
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
    // The scheme carries ink, ink2, ink3 and danger (see buildAppTheme), so
    // the row also works in forms that are not restyled yet.
    final scheme = Theme.of(context).colorScheme;
    final note = errorText ?? helperText;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => _pick(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      children: [
                        // At most half the row; the time takes the rest, so
                        // it and the chevron end at the right edge.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth / 2,
                          ),
                          child: Text(
                            label,
                            style: AppTypography.formLabel.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            formatDateTime(value),
                            textAlign: TextAlign.end,
                            style: AppTypography.formValue.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: scheme.outline,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    note,
                    style: AppTypography.caption.copyWith(
                      color: errorText != null
                          ? scheme.error
                          : scheme.onSurfaceVariant,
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
