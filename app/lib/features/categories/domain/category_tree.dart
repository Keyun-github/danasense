import 'category.dart';

final _spaces = RegExp(r'\s+');

/// Two names that normalize to the same text count as the same category.
String normalizeName(String name) =>
    name.trim().toLowerCase().replaceAll(_spaces, ' ');

int _byName(Category a, Category b) =>
    normalizeName(a.name).compareTo(normalizeName(b.name));

int _byOrder(Category a, Category b) {
  final order = a.sortOrder.compareTo(b.sortOrder);
  return order != 0 ? order : _byName(a, b);
}

class CategoryRow {
  const CategoryRow(
    this.category, {
    required this.depth,
    required this.isFirst,
    required this.isLast,
  });

  final Category category;

  /// 0 for a parent, 1 for a sub.
  final int depth;

  /// Position among its active siblings.
  final bool isFirst;
  final bool isLast;
}

List<Category> _activeSiblings(
  List<Category> all,
  CategoryType type,
  String? parentId,
) =>
    all
        .where((c) => !c.archived && c.type == type && c.parentId == parentId)
        .toList()
      ..sort(_byOrder);

/// Active categories of [type]: each parent followed by its subs.
List<CategoryRow> activeTree(List<Category> all, CategoryType type) {
  final rows = <CategoryRow>[];
  void addSiblings(String? parentId, int depth) {
    final siblings = _activeSiblings(all, type, parentId);
    for (final (index, category) in siblings.indexed) {
      rows.add(
        CategoryRow(
          category,
          depth: depth,
          isFirst: index == 0,
          isLast: index == siblings.length - 1,
        ),
      );
      if (depth == 0) addSiblings(category.id, 1);
    }
  }

  addSiblings(null, 0);
  return rows;
}

List<Category> archivedOf(List<Category> all, CategoryType type) =>
    all.where((c) => c.archived && c.type == type).toList()..sort(_byName);

/// Sort order that puts a new category after its siblings, archived included.
int nextSortOrder(
  List<Category> all, {
  required CategoryType type,
  String? parentId,
}) => all
    .where((c) => c.type == type && c.parentId == parentId)
    .fold(0, (next, c) => c.sortOrder >= next ? c.sortOrder + 1 : next);

/// Moves a category [delta] places among its active siblings. Returns the sort
/// orders that change, or nothing when it would move past either end.
Map<String, int> reorderSiblings(List<Category> all, String id, int delta) {
  final moved = all.firstWhere((c) => c.id == id);
  final siblings = _activeSiblings(all, moved.type, moved.parentId);
  final from = siblings.indexWhere((c) => c.id == id);
  final to = from + delta;
  if (from < 0 || to < 0 || to >= siblings.length) return const {};

  siblings.insert(to, siblings.removeAt(from));
  return {
    for (final (index, category) in siblings.indexed)
      if (category.sortOrder != index) category.id: index,
  };
}
