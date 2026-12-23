import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glass/large_title_scaffold.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../application/categories_controller.dart';
import '../domain/category.dart';
import '../domain/category_selection.dart';
import 'category_form.dart';
import 'category_selection_list.dart';

/// The page where categories are ticked, then saved in one batch. Used by
/// onboarding and by "Tambah dari template". Nothing is written until the
/// button is tapped.
class CategoryPicker extends ConsumerStatefulWidget {
  const CategoryPicker({
    super.key,
    required this.title,
    this.actions = const [],
    this.leading,
    required this.initial,
    this.existing = const [],
    required this.submitLabel,
    required this.canSubmit,
    this.blockedHint,
    this.intro,
    this.allowCustom = false,
    this.onSaved,
  });

  /// The page's large title, with [leading] before it and [actions] after.
  final String title;
  final List<Widget> actions;
  final Widget? leading;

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
    final result = await Navigator.of(context).push(
      sheetRoute<CategoryFormResult>(
        reduceMotion: MediaQuery.disableAnimationsOf(context),
        child: Builder(
          builder: (sheetContext) => CategoryForm(
            sheetTitle: 'Kategori baru',
            submitLabel: 'Tambah',
            type: CategoryType.expense,
            allowTypeChoice: true,
            parentOptionsFor: (type) => [
              for (final node in _selection.nodes)
                if (node.type == type && node.parentKey == null)
                  ParentOption(node.key, node.name),
            ],
            onSubmit: (result) async => Navigator.pop(sheetContext, result),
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
    final colors = AppColors.of(context);
    final ready = widget.canSubmit(_selection);
    return LargeTitleScaffold(
      title: widget.title,
      actions: widget.actions,
      leading: widget.leading,
      namesRoute: true,
      slivers: [
        // One box: rows and the button stay built when scrolled out of view.
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.intro case final intro?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Text(
                    intro,
                    style: AppTypography.body.copyWith(color: colors.ink2),
                  ),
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
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Buat kategori sendiri'),
                  ),
                ),
            ],
          ),
        ),
      ],
      bottomBar: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (_error case final error?)
            Text(
              error,
              key: const Key('category-picker-error'),
              style: TextStyle(color: colors.danger),
            ),
          if (widget.blockedHint case final hint? when !ready)
            Text(
              hint,
              style: AppTypography.caption.copyWith(color: colors.ink2),
            ),
          FilledButton(
            onPressed: ready && !_submitted ? _save : null,
            child: Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}
