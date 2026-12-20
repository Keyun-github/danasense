import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/categories/data/category_repository.dart';
import 'package:danasense/features/categories/domain/category.dart';

/// In-memory [CategoryRepository] that records every write.
class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository({List<Category> initial = const []})
    : _categories = [...initial];

  List<Category> _categories;
  int _nextId = 1;

  /// Every write, in order, e.g. `createMany:3` or `delete:c3`.
  final List<String> calls = [];
  List<CategoryDraft> lastCreated = [];
  CategoryDraft? lastUpdate;
  Map<String, int>? lastReorder;

  /// The next write throws this once.
  AppFailure? failNext;

  /// [list] throws this while it is set.
  AppFailure? listError;

  /// Writes wait on this while it is set.
  Completer<void>? hold;

  Future<void> _write(String call) async {
    calls.add(call);
    if (hold != null) await hold!.future;
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  void _change(String id, Category Function(Category c) change) =>
      _categories = [for (final c in _categories) c.id == id ? change(c) : c];

  String _newId() {
    while (_categories.any((c) => c.id == 'c$_nextId')) {
      _nextId++;
    }
    return 'c$_nextId';
  }

  @override
  Future<List<Category>> list() async {
    if (listError != null) throw listError!;
    return [..._categories];
  }

  @override
  Future<void> createMany(List<CategoryDraft> drafts) async {
    lastCreated = drafts;
    await _write('createMany:${drafts.length}');
    for (final draft in drafts) {
      _categories = [
        ..._categories,
        Category(
          id: draft.id ?? _newId(),
          parentId: draft.parentId,
          name: draft.name,
          type: draft.type,
          icon: draft.icon,
          color: draft.color,
          sortOrder: draft.sortOrder,
          archived: false,
        ),
      ];
    }
  }

  @override
  Future<void> update(String id, CategoryDraft draft) async {
    lastUpdate = draft;
    await _write('update:$id');
    _change(
      id,
      (c) => c.copyWith(
        name: draft.name,
        parentId: draft.parentId,
        icon: draft.icon,
        color: draft.color,
        sortOrder: draft.sortOrder,
      ),
    );
  }

  @override
  Future<void> reorder(Map<String, int> sortOrders) async {
    lastReorder = sortOrders;
    await _write('reorder');
    for (final MapEntry(:key, :value) in sortOrders.entries) {
      _change(key, (c) => c.copyWith(sortOrder: value));
    }
  }

  @override
  Future<void> setArchived(String id, bool archived) async {
    await _write('setArchived:$id:$archived');
    _change(id, (c) => c.copyWith(archived: archived));
  }

  @override
  Future<void> delete(String id) async {
    await _write('delete:$id');
    _categories = [
      for (final c in _categories)
        if (c.id != id) c,
    ];
  }
}
