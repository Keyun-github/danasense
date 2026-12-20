import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../domain/category.dart';
import 'category_style.dart';

/// A category that can be chosen as parent.
class ParentOption {
  const ParentOption(this.key, this.label);

  final String key;
  final String label;
}

class CategoryFormResult {
  const CategoryFormResult({
    required this.name,
    required this.type,
    this.parentKey,
    required this.icon,
    required this.color,
  });

  final String name;
  final CategoryType type;
  final String? parentKey;
  final String icon;
  final String color;
}

/// Creates or edits a category. After a successful [onSubmit] the form stays
/// disabled, because its screen is about to close.
class CategoryForm extends StatefulWidget {
  const CategoryForm({
    super.key,
    required this.type,
    this.allowTypeChoice = false,
    required this.parentOptionsFor,
    this.initial,
    this.canHaveParent = true,
    required this.submitLabel,
    required this.onSubmit,
  });

  final CategoryType type;
  final bool allowTypeChoice;
  final List<ParentOption> Function(CategoryType type) parentOptionsFor;
  final CategoryFormResult? initial;

  /// False when the category has subs: there are only two levels.
  final bool canHaveParent;
  final String submitLabel;

  /// May throw [AppFailure].
  final Future<void> Function(CategoryFormResult result) onSubmit;

  @override
  State<CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<CategoryForm> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late CategoryType _type = widget.initial?.type ?? widget.type;
  late String? _parentKey = widget.initial?.parentKey;
  late String _icon = widget.initial?.icon ?? kDefaultCategoryIcon;
  late String _color = widget.initial?.color ?? kCategoryColors.first;

  bool _nameTouched = false;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // A second tap can arrive before the disabled button is drawn.
    if (_submitted) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        CategoryFormResult(
          name: _name.text.trim(),
          type: _type,
          parentKey: _parentKey,
          icon: _icon,
          color: _color,
        ),
      );
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _submitted = false;
        _error = failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nameMissing = _name.text.trim().isEmpty;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          TextField(
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Nama kategori',
              border: const OutlineInputBorder(),
              errorText: _nameTouched && nameMissing
                  ? 'Nama wajib diisi'
                  : null,
            ),
            onChanged: (_) => setState(() => _nameTouched = true),
          ),
          if (widget.allowTypeChoice)
            SegmentedButton<CategoryType>(
              showSelectedIcon: false,
              segments: [
                for (final type in CategoryType.values)
                  ButtonSegment(value: type, label: Text(type.label)),
              ],
              selected: {_type},
              onSelectionChanged: (types) => setState(() {
                _type = types.single;
                _parentKey = null;
              }),
            ),
          if (widget.canHaveParent)
            KeyedSubtree(
              key: const Key('category-parent'),
              child: DropdownButtonFormField<String?>(
                // A new type starts again without a parent.
                key: ValueKey(_type),
                initialValue: _parentKey,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Induk (opsional)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(child: Text('Tanpa induk')),
                  for (final option in widget.parentOptionsFor(_type))
                    DropdownMenuItem(
                      value: option.key,
                      child: Text(
                        option.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (key) => setState(() => _parentKey = key),
              ),
            )
          else
            const Text(
              'Kategori ini punya sub-kategori, jadi tidak bisa dijadikan sub.',
            ),
          Text('Ikon', style: theme.textTheme.labelLarge),
          Wrap(
            children: [
              for (final MapEntry(:key, :value) in kCategoryIcons.entries)
                IconButton(
                  key: Key('icon-$key'),
                  isSelected: key == _icon,
                  style: IconButton.styleFrom(
                    backgroundColor: key == _icon
                        ? theme.colorScheme.primaryContainer
                        : null,
                  ),
                  icon: Icon(value),
                  onPressed: () => setState(() => _icon = key),
                ),
            ],
          ),
          Text('Warna', style: theme.textTheme.labelLarge),
          Wrap(
            children: [
              for (final color in kCategoryColors)
                IconButton(
                  key: Key('color-$color'),
                  isSelected: color == _color,
                  icon: CircleAvatar(
                    radius: 16,
                    backgroundColor: categoryColor(
                      color,
                      theme.colorScheme.primary,
                    ),
                    child: color == _color
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                  onPressed: () => setState(() => _color = color),
                ),
            ],
          ),
          if (_error != null)
            Text(
              _error!,
              key: const Key('category-form-error'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          FilledButton(
            onPressed: nameMissing || _submitted ? null : _submit,
            child: Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}
