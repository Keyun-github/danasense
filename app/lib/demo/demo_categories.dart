import 'package:uuid/uuid.dart';

import '../features/categories/data/category_repository.dart';
import '../features/categories/domain/category.dart';
import 'demo_store.dart';

class DemoCategoryRepository implements CategoryRepository {
  const DemoCategoryRepository(this._store);

  final DemoStore _store;

  Map<String, Category> get _categories => _store.categories;

  @override
  Future<List<Category>> list() async => [..._categories.values];

  @override
  Future<void> createMany(List<CategoryDraft> drafts) async {
    final added = <String, Category>{};
    for (final draft in drafts) {
      final id = draft.id ?? const Uuid().v4();
      added[id] = _fill(
        Category(
          id: id,
          parentId: null,
          name: '',
          type: draft.type,
          icon: null,
          color: null,
          sortOrder: 0,
          archived: false,
        ),
        draft,
      );
    }
    _write(added);
  }

  @override
  Future<void> update(String id, CategoryDraft draft) async {
    final category = _categories[id];
    if (category != null) _write({id: _fill(category, draft)});
  }

  static Category _fill(Category category, CategoryDraft draft) =>
      category.copyWith(
        name: draft.name.trim(),
        parentId: draft.parentId,
        icon: draft.icon,
        color: draft.color,
        sortOrder: draft.sortOrder,
      );

  @override
  Future<void> reorder(Map<String, int> sortOrders) async =>
      _categories.updateAll(
        (id, category) =>
            category.copyWith(sortOrder: sortOrders[id] ?? category.sortOrder),
      );

  @override
  Future<void> setArchived(String id, bool archived) async => _write({
    for (final category in _categories.values)
      if (category.id == id || (archived && category.parentId == id))
        category.id: category.copyWith(archived: archived),
  });

  @override
  Future<void> delete(String id) async {
    if (!_expenseIsLeft({..._categories}..remove(id))) breakRule('DS201');
    if (_store.transactions.values.any(
          (transaction) =>
              transaction.lines.any((line) => line.categoryId == id),
        ) ||
        _store.budgets.values.any((budget) => budget.categoryId == id) ||
        _categories.values.any((category) => category.parentId == id)) {
      breakRule('23503');
    }
    _categories.remove(id);
    if (_store.adminFeeCategoryId == id) _store.adminFeeCategoryId = null;
  }

  /// Stores all of [changed], or nothing when a rule is broken.
  void _write(Map<String, Category> changed) {
    final after = {..._categories, ...changed};
    if (!_expenseIsLeft(after)) breakRule('DS201');
    for (final category in changed.values) {
      final parent = after[category.parentId];
      if (!category.archived && (parent?.archived ?? false)) {
        breakRule('DS204');
      }
    }
    _categories.addAll(changed);
  }

  /// False when [after] has lost the last active expense category.
  bool _expenseIsLeft(Map<String, Category> after) {
    bool any(Map<String, Category> categories) => categories.values.any(
      (category) => category.type == CategoryType.expense && !category.archived,
    );
    return any(after) || !any(_categories);
  }
}
