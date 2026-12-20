import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors.dart';
import '../domain/category.dart';
import 'category_repository.dart';

/// RLS limits every query to the signed-in user.
class SupabaseCategoryRepository implements CategoryRepository {
  const SupabaseCategoryRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Category>> list() => guardDb(() async {
    final rows = await _client
        .from('categories')
        .select('id,parent_id,name,type,icon,color,sort_order,archived');
    return rows.map(Category.fromJson).toList();
  });

  @override
  Future<void> createMany(List<CategoryDraft> drafts) => guardDb(
    () => _client.from('categories').insert(
      [for (final draft in drafts) draft.toInsertRow()],
      // A draft without an id must get a generated one, not NULL.
      defaultToNull: false,
    ),
  );

  @override
  Future<void> update(String id, CategoryDraft draft) => guardDb(
    () => _client.from('categories').update(draft.toUpdateRow()).eq('id', id),
  );

  @override
  Future<void> reorder(Map<String, int> sortOrders) => guardDb(() async {
    for (final MapEntry(key: id, value: sortOrder) in sortOrders.entries) {
      await _client
          .from('categories')
          .update({'sort_order': sortOrder})
          .eq('id', id);
    }
  });

  @override
  Future<void> setArchived(String id, bool archived) => guardDb(
    () =>
        _client.from('categories').update({'archived': archived}).eq('id', id),
  );

  @override
  Future<void> delete(String id) =>
      guardDb(() => _client.from('categories').delete().eq('id', id));
}
