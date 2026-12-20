import 'package:material_ui/material_ui.dart';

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

/// A dropdown that always shows [value], also when the parent changes it. A
/// value that is not among [choices] counts as nothing chosen. Without choices
/// the field is disabled.
class ChoiceField<T extends Object> extends StatelessWidget {
  const ChoiceField({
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

  @override
  Widget build(BuildContext context) {
    final known = choices.any((choice) => choice.value == value);
    return InputDecorator(
      isEmpty: !known,
      decoration: InputDecoration(
        labelText: label,
        enabled: choices.isNotEmpty,
        border: const OutlineInputBorder(),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: known ? value : null,
          isExpanded: true,
          isDense: true,
          menuMaxHeight: 400,
          // As in a text field, instead of the bolder default.
          style: Theme.of(context).textTheme.bodyLarge,
          selectedItemBuilder: (context) => [
            for (final choice in choices) _ChoiceText(choice),
          ],
          items: [
            for (final choice in choices)
              DropdownMenuItem(
                value: choice.value,
                child: Padding(
                  padding: EdgeInsets.only(left: 24.0 * choice.depth),
                  child: _ChoiceText(choice),
                ),
              ),
          ],
          onChanged: choices.isEmpty
              ? null
              : (value) {
                  if (value != null) onChanged(value);
                },
        ),
      ),
    );
  }
}

class _ChoiceText extends StatelessWidget {
  const _ChoiceText(this.choice);

  final Choice<Object> choice;

  @override
  Widget build(BuildContext context) {
    final label = Text(choice.label, overflow: TextOverflow.ellipsis);
    if (choice.trailing == null) return label;
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Flexible(child: label),
          // A very long amount shrinks, so part of the label stays visible.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.7),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(choice.trailing!),
            ),
          ),
        ],
      ),
    );
  }
}
