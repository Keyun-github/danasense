import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../../core/widgets/solid/pill_segmented.dart';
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

/// Creates or edits a category. With [sheetTitle] it is a sheet page with the
/// [submitLabel] button in its header (spec §7 item 9); without, it is only the
/// fields and that button. After a successful [onSubmit] the form stays
/// disabled, because its screen is about to close.
class CategoryForm extends StatefulWidget {
  const CategoryForm({
    super.key,
    required this.type,
    this.allowTypeChoice = false,
    required this.parentOptionsFor,
    this.initial,
    this.canHaveParent = true,
    this.sheetTitle,
    this.submitLabel = 'Simpan',
    required this.onSubmit,
  });

  final CategoryType type;
  final bool allowTypeChoice;
  final List<ParentOption> Function(CategoryType type) parentOptionsFor;
  final CategoryFormResult? initial;

  /// False when the category has subs: there are only two levels.
  final bool canHaveParent;

  /// The sheet header title; null for the form without a page of its own.
  final String? sheetTitle;

  /// The header button's text in a sheet, else the button under the fields.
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
  final _errorKey = GlobalKey();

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
      revealAfterBuild(_errorKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nameMissing = _name.text.trim().isEmpty;
    final onSave = nameMissing || _submitted ? null : _submit;
    final colors = AppColors.of(context);
    final error = _error == null
        ? null
        : Semantics(
            key: _errorKey,
            liveRegion: true,
            child: Text(
              _error!,
              key: const Key('category-form-error'),
              style: AppTypography.body.copyWith(color: colors.danger),
            ),
          );

    /// A heading over a cell of round choices.
    Widget choices(String title, List<Widget> buttons) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            title,
            style: AppTypography.group.copyWith(color: colors.ink),
          ),
        ),
        FormCell(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Wrap(spacing: 4, runSpacing: 4, children: buttons),
            ),
          ],
        ),
      ],
    );

    final fields = <Widget>[
      FormCell(
        children: [
          TextField(
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            decoration: cellFieldDecoration(
              labelText: 'Nama kategori',
              errorText: _nameTouched && nameMissing
                  ? 'Nama wajib diisi'
                  : null,
              counterText: '',
              contentPadding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            ),
            onChanged: (_) => setState(() => _nameTouched = true),
          ),
        ],
      ),
      if (widget.allowTypeChoice)
        PillSegmented<CategoryType>(
          segments: [
            for (final type in CategoryType.values)
              ButtonSegment(value: type, label: Text(type.label)),
          ],
          selected: _type,
          onChanged: (type) => setState(() {
            _type = type;
            _parentKey = null;
          }),
        ),
      if (widget.canHaveParent)
        FormCell(
          children: [
            KeyedSubtree(
              key: const Key('category-parent'),
              child: ChoiceField<String>(
                label: 'Induk (opsional)',
                // '' is "Tanpa induk"; a new type starts with it again.
                value: _parentKey ?? '',
                choices: [
                  const Choice('', 'Tanpa induk'),
                  for (final option in widget.parentOptionsFor(_type))
                    Choice(option.key, option.label),
                ],
                onChanged: (key) =>
                    setState(() => _parentKey = key.isEmpty ? null : key),
              ),
            ),
          ],
        )
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Kategori ini punya sub-kategori, jadi tidak bisa dijadikan sub.',
            style: AppTypography.caption.copyWith(color: colors.ink2),
          ),
        ),
      choices('Ikon', [
        for (final MapEntry(:key, :value) in kCategoryIcons.entries)
          IconButton(
            key: Key('icon-$key'),
            isSelected: key == _icon,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(48),
              backgroundColor: key == _icon ? colors.selected : colors.well,
              foregroundColor: key == _icon ? colors.onSelected : colors.ink,
            ),
            icon: Icon(value),
            onPressed: () => setState(() => _icon = key),
          ),
      ]),
      choices('Warna', [
        for (final color in kCategoryColors)
          IconButton(
            key: Key('color-$color'),
            isSelected: color == _color,
            // No padding: the ringed swatch is 40 of the 48 dp.
            style: IconButton.styleFrom(
              fixedSize: const Size.square(48),
              padding: EdgeInsets.zero,
            ),
            icon: _Swatch(
              color: categoryColor(color, colors.ink2),
              selected: color == _color,
            ),
            onPressed: () => setState(() => _color = color),
          ),
      ]),
    ];

    Widget column(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: children,
    );

    final title = widget.sheetTitle;
    if (title != null) {
      // The error sits above the first cell, where the header button is.
      return SheetPage(
        title: title,
        saveLabel: widget.submitLabel,
        onSave: onSave,
        body: column([?error, ...fields]),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: column([
        ...fields,
        ?error,
        FilledButton(onPressed: onSave, child: Text(widget.submitLabel)),
      ]),
    );
  }
}

/// A 32-dp circle of a category color. When selected it has a check and a
/// ring 2 dp away, so the choice does not rest on color alone.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected});

  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final circle = CircleAvatar(
      radius: 16,
      backgroundColor: color,
      child: selected
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
          : null,
    );
    if (!selected) return circle;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.of(context).ink, width: 2),
      ),
      // The 2-dp ring and the 2-dp gap inside it.
      child: Padding(padding: const EdgeInsets.all(4), child: circle),
    );
  }
}
