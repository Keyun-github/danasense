import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../domain/category.dart';

/// Category storage. Every method throws [AppFailure] only.
abstract class CategoryRepository {
  /// Every category, archived ones included.
  Future<List<Category>> list();

  /// One insert request: either every draft is saved or none is. Parents must
  /// come before their subs.
  Future<void> createMany(List<CategoryDraft> drafts);

  Future<void> update(String id, CategoryDraft draft);

  /// Category id -> new sort order.
  Future<void> reorder(Map<String, int> sortOrders);

  Future<void> setArchived(String id, bool archived);
  Future<void> delete(String id);
}

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) =>
      throw UnimplementedError('Override categoryRepositoryProvider in main()'),
);
