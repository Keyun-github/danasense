import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors.dart';
import '../../../core/widgets/content_width.dart';
import '../application/categories_controller.dart';
import '../domain/category.dart';
import '../domain/category_selection.dart';
import 'category_form.dart';
import 'category_selection_list.dart';

/// Tick categories, then save them in one batch. Used by onboarding and by
/// "Tambah dari template". Nothing is written until the button is tapped.
class CategoryPicker extends ConsumerStatefulWidget {
  const CategoryPicker({
    super.key,
    required this.initial,
    this.existing = const [],
    required this.submitLabel,
    required this.canSubmit,
    this.blockedHint,
    this.intro,
    this.allowCustom = false,
    this.onSaved,
  });

  final CategorySelection initial;

  /// Categories the user already has.
  final List<Category> existing;

  final String submitLabel;
  final bool Function(CategorySelection selection) canSubmit;

  /// Shown above the button while [canSubmit] is false.
  final String? blockedHint;

  final String? intro;

  /// Adds "Buat kategori sendiri".
  final bool allowCustom;

  final VoidCallback? onSaved;

  @override
  ConsumerState<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends ConsumerState<CategoryPicker> {
  late CategorySelection _selection = widget.initial;
  bool _submitted = false;
  String? _error;

  Future<void> _save() async {
    // A second tap can arrive before the disabled button is drawn.
    if (_submitted) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    try {
      await ref
          .read(categoriesProvider.notifier)
          .createMany(
            _selection.toDrafts(
              existing: widget.existing,
              newId: const Uuid().v4,
            ),
          );
      // Stays disabled: the screen is about to close.
      if (mounted) widget.onSaved?.call();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _submitted = false;
        _error = failure.message;
      });
    }
  }

  Future<void> _addCustom() async {
    final result = await showModalBottomSheet<CategoryFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: CategoryForm(
            type: CategoryType.expense,
            allowTypeChoice: true,
            parentOptionsFor: (type) => [
              for (final node in _selection.nodes)
                if (node.type == type && node.parentKey == null)
                  ParentOption(node.key, node.name),
            ],
            submitLabel: 'Tambah',
            onSubmit: (result) async => Navigator.pop(context, result),
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(
      () => _selection = _selection.addCustom(
        name: result.name,
        type: result.type,
        parentKey: result.parentKey,
        icon: result.icon,
        color: result.color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = widget.canSubmit(_selection);
    return ContentWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.intro case final intro?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Text(intro),
                    ),
                  CategorySelectionList(
                    selection: _selection,
                    onToggle: (key) =>
                        setState(() => _selection = _selection.toggle(key)),
                  ),
                  if (widget.allowCustom)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: OutlinedButton.icon(
                        onPressed: _submitted ? null : _addCustom,
                        icon: const Icon(Icons.add),
                        label: const Text('Buat kategori sendiri'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  if (_error case final error?)
                    Text(
                      error,
                      key: const Key('category-picker-error'),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  if (widget.blockedHint case final hint? when !ready)
                    Text(hint),
                  FilledButton(
                    onPressed: ready && !_submitted ? _save : null,
                    child: Text(widget.submitLabel),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
