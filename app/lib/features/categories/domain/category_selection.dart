import 'category.dart';
import 'category_templates.dart';
import 'category_tree.dart';

/// One tickable row: a template, or a category the user typed ([custom]).
class SelectableCategory {
  const SelectableCategory({
    required this.key,
    required this.name,
    required this.type,
    this.parentKey,
    this.existingParentId,
    this.existingParentName,
    required this.icon,
    required this.color,
    this.checked = false,
    this.custom = false,
  });

  final String key;
  final String name;
  final CategoryType type;

  /// Parent among the selectable rows.
  final String? parentKey;

  /// Parent that is already saved.
  final String? existingParentId;
  final String? existingParentName;

  final String icon;
  final String color;
  final bool checked;
  final bool custom;

  SelectableCategory _withChecked(bool checked) => SelectableCategory(
    key: key,
    name: name,
    type: type,
    parentKey: parentKey,
    existingParentId: existingParentId,
    existingParentName: existingParentName,
    icon: icon,
    color: color,
    checked: checked,
    custom: custom,
  );
}

/// Which categories the user wants to create. Immutable; nothing is written
/// until [toDrafts] is saved.
class CategorySelection {
  const CategorySelection(this.nodes);

  /// Every template, unchecked.
  factory CategorySelection.fromTemplates(List<CategoryTemplate> templates) =>
      CategorySelection.missingFrom(templates, const []);

  /// Only the templates the user does not have yet. The same type, level and
  /// name counts as existing, archived categories included.
  factory CategorySelection.missingFrom(
    List<CategoryTemplate> templates,
    List<Category> existing,
  ) {
    List<Category> matches(CategoryTemplate template, {required bool sub}) => [
      for (final c in existing)
        if (c.type == template.type &&
            (c.parentId != null) == sub &&
            normalizeName(c.name) == normalizeName(template.name))
          c,
    ];

    final nodes = <SelectableCategory>[];
    for (final parent in templates) {
      final saved = matches(parent, sub: false);
      final active = saved.where((c) => !c.archived).firstOrNull;
      // New subs cannot go under an archived parent.
      if (saved.isNotEmpty && active == null) continue;

      final key = 'tpl:${parent.type.name}:${parent.name}';
      if (active == null) {
        nodes.add(
          SelectableCategory(
            key: key,
            name: parent.name,
            type: parent.type,
            icon: parent.icon,
            color: parent.color,
          ),
        );
      }
      for (final child in parent.children) {
        if (matches(child, sub: true).isNotEmpty) continue;
        nodes.add(
          SelectableCategory(
            key: '$key/${child.name}',
            name: child.name,
            type: child.type,
            parentKey: active == null ? key : null,
            existingParentId: active?.id,
            existingParentName: active?.name,
            icon: child.icon,
            color: child.color,
          ),
        );
      }
    }
    return CategorySelection(nodes);
  }

  final List<SelectableCategory> nodes;

  bool get hasChecked => nodes.any((n) => n.checked);

  bool get hasCheckedExpense =>
      nodes.any((n) => n.checked && n.type == CategoryType.expense);

  /// Checking a sub also checks its parent; unchecking a parent also unchecks
  /// its subs.
  CategorySelection toggle(String key) {
    final target = nodes.firstWhere((n) => n.key == key);
    final checked = !target.checked;
    return CategorySelection([
      for (final node in nodes)
        if (node.key == key ||
            (checked && node.key == target.parentKey) ||
            (!checked && node.parentKey == key))
          node._withChecked(checked)
        else
          node,
    ]);
  }

  /// Adds a category the user typed, already checked together with its parent.
  CategorySelection addCustom({
    required String name,
    required CategoryType type,
    String? parentKey,
    required String icon,
    required String color,
  }) {
    final key = 'custom:${nodes.where((n) => n.custom).length + 1}';
    return CategorySelection([
      ...nodes,
      SelectableCategory(
        key: key,
        name: name.trim(),
        type: type,
        parentKey: parentKey,
        icon: icon,
        color: color,
        custom: true,
      ),
    ]).toggle(key);
  }

  /// The checked categories as one batch: parents first, then their subs.
  List<CategoryDraft> toDrafts({
    required List<Category> existing,
    required String Function() newId,
  }) {
    final checked = nodes.where((n) => n.checked);
    final ids = {for (final node in checked) node.key: newId()};
    final nextOrder = <(CategoryType, String?), int>{};

    CategoryDraft draft(SelectableCategory node) {
      final parentId = node.existingParentId ?? ids[node.parentKey];
      final siblings = (node.type, parentId);
      final sortOrder =
          nextOrder[siblings] ??
          nextSortOrder(existing, type: node.type, parentId: parentId);
      nextOrder[siblings] = sortOrder + 1;
      return CategoryDraft(
        id: ids[node.key],
        name: node.name.trim(),
        type: node.type,
        parentId: parentId,
        icon: node.icon,
        color: node.color,
        sortOrder: sortOrder,
      );
    }

    bool isSub(SelectableCategory node) =>
        node.parentKey != null || node.existingParentId != null;
    return [
      ...checked.where((n) => !isSub(n)).map(draft),
      ...checked.where(isSub).map(draft),
    ];
  }
}
