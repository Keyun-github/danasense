import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'glass/glass_menu.dart';
import 'trailing_amount.dart';

class Choice<T> {
  const Choice(this.value, this.label, {this.trailing, this.depth = 0});

  final T value;

  /// Cut off with an ellipsis when it does not fit.
  final String label;

  /// Shown after [label], always in full: it shrinks instead of being cut off.
  final String? trailing;

  /// Indentation in the open menu.
  final int depth;
}

/// Opens the glass menu below the widget of [context] with [choices], marking
/// [value]. Resolves to the picked value, or null when dismissed.
Future<T?> showChoiceMenu<T extends Object>(
  BuildContext context, {
  required List<Choice<T>> choices,
  required T? value,
}) {
  final box = context.findRenderObject()! as RenderBox;
  final anchor = box.localToGlobal(Offset.zero) & box.size;
  return showGlassMenu<T>(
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
}

/// A picker that opens the glass menu. Shows [value]; a value that is not
/// among [choices] counts as nothing chosen. Without choices the field is
/// disabled. The row form (default) is a label with the chosen value at the
/// right, or under it when there is no room; the compact form is a small button
/// for a toolbar.
class ChoiceField<T extends Object> extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
    this.placeholder,
    this.compact = false,
    this.leading,
  });

  final String label;
  final T? value;
  final List<Choice<T>> choices;
  final ValueChanged<T> onChanged;

  /// Shown in the row form as the value while nothing is chosen.
  final String? placeholder;
  final bool compact;
  final Widget? leading;

  Future<void> _open(BuildContext context) async {
    final picked = await showChoiceMenu<T>(
      context,
      choices: choices,
      value: value,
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

    return Semantics(
      button: true,
      label: label,
      value: chosen?.label ?? placeholder,
      enabled: enabled,
      excludeSemantics: true,
      onTap: enabled ? () => _open(context) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => _open(context) : null,
        child: compact
            ? _compact(colors, chosen, enabled)
            : _row(colors, chosen, enabled),
      ),
    );
  }

  /// The most of the value's room that its trailing part takes, so part of the
  /// label stays visible.
  static const _trailingFraction = 0.7;

  Widget _row(AppColors colors, Choice<T>? chosen, bool enabled) {
    final labelText = Text(
      label,
      style: AppTypography.formLabel.copyWith(
        color: enabled ? colors.ink : colors.ink2,
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, row) {
                  final value = chosen?.label ?? placeholder;
                  if (value == null) return labelText;
                  // At most half the row; the value takes the rest, so it and
                  // the chevron end at the right edge.
                  final labelWidth = math.min(
                    textWidth(context, label, AppTypography.formLabel),
                    row.maxWidth / 2,
                  );
                  final room = row.maxWidth - labelWidth - 12;
                  final trailing = chosen?.trailing;
                  final trailingShrinks =
                      trailing != null &&
                      textWidth(context, trailing, AppTypography.formValue) >
                          room * _trailingFraction;
                  final labelBreaks = label
                      .split(' ')
                      .any(
                        (word) =>
                            textWidth(context, word, AppTypography.formLabel) >
                            row.maxWidth / 2,
                      );
                  if (trailingShrinks || labelBreaks) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [labelText, _value(colors, value, trailing)],
                    );
                  }
                  return Row(
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: row.maxWidth / 2),
                        child: labelText,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _value(colors, value, trailing)),
                    ],
                  );
                },
              ),
            ),
            if (enabled) ...[
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, size: 20, color: colors.ink3),
            ],
          ],
        ),
      ),
    );
  }

  Widget _value(AppColors colors, String text, String? trailing) {
    final style = AppTypography.formValue.copyWith(color: colors.ink2);
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          if (trailing != null)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * _trailingFraction,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(trailing, maxLines: 1, style: style),
              ),
            ),
        ],
      ),
    );
  }

  Widget _compact(AppColors colors, Choice<T>? chosen, bool enabled) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Flexible(
            child: Text(
              chosen?.label ?? label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.smallLabel.copyWith(color: colors.ink2),
            ),
          ),
          if (enabled) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: colors.ink2,
            ),
          ],
        ],
      ),
    );
  }
}
