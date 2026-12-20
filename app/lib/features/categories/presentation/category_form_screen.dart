import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/content_width.dart';
import '../application/categories_controller.dart';
import '../domain/category.dart';
import '../domain/category_tree.dart';
import 'category_form.dart';
import 'category_style.dart';

/// "Kategori baru" of [type], or "Ubah kategori" when [categoryId] is set.
/// The type of an existing category cannot be changed.
class CategoryFormScreen extends ConsumerWidget {
  const CategoryFormScreen({super.key, this.categoryId, this.type});

  final String? categoryId;
  final CategoryType? type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = categoryId;
    final all = ref.watch(categoriesProvider).value ?? const <Category>[];
    final edited = all.where((c) => c.id == id).firstOrNull;

    Future<void> save(CategoryFormResult result) async {
      final parentId = result.parentKey;
      final staysInPlace = edited != null && edited.parentId == parentId;
      final draft = CategoryDraft(
        name: result.name,
        type: result.type,
        parentId: parentId,
        icon: result.icon,
        color: result.color,
        sortOrder: staysInPlace
            ? edited.sortOrder
            : nextSortOrder(all, type: result.type, parentId: parentId),
      );
      final controller = ref.read(categoriesProvider.notifier);
      await (id == null
          ? controller.createMany([draft])
          : controller.edit(id, draft));
      if (!context.mounted) return;
      context.canPop() ? context.pop() : context.go(Routes.kategori);
    }

    List<ParentOption> parentOptions(CategoryType type) => [
      for (final row in activeTree(all, type))
        if (row.depth == 0 && row.category.id != id)
          ParentOption(row.category.id, row.category.name),
      // An archived parent stays selectable for the sub it already has.
      for (final c in all)
        if (c.archived && c.id == edited?.parentId) ParentOption(c.id, c.name),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(id == null ? 'Kategori baru' : 'Ubah kategori'),
      ),
      body: ContentWidth(
        child: id != null && edited == null
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Kategori tidak ditemukan.',
                  textAlign: TextAlign.center,
                ),
              )
            : SingleChildScrollView(
                // Edge to edge: keep Simpan clear of the system navigation bar.
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                child: CategoryForm(
                  type: edited?.type ?? type ?? CategoryType.expense,
                  initial: edited == null
                      ? null
                      : CategoryFormResult(
                          name: edited.name,
                          type: edited.type,
                          parentKey: edited.parentId,
                          icon: edited.icon ?? kDefaultCategoryIcon,
                          color: edited.color ?? kCategoryColors.first,
                        ),
                  canHaveParent:
                      id == null || !all.any((c) => c.parentId == id),
                  parentOptionsFor: parentOptions,
                  submitLabel: 'Simpan',
                  onSubmit: save,
                ),
              ),
      ),
    );
  }
}
