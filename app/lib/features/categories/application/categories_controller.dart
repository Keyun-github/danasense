import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/current_user.dart';
import '../data/category_repository.dart';
import '../domain/category.dart';

final categoriesProvider =
    AsyncNotifierProvider<CategoriesController, List<Category>>(
      CategoriesController.new,
    );

/// Every category of the signed-in user, archived ones included. Writes throw
/// `AppFailure` when they are rejected and leave the list as it was.
class CategoriesController extends AsyncNotifier<List<Category>> {
  @override
  Future<List<Category>> build() async {
    if (ref.watch(currentUserIdProvider) == null) return const [];
    return ref.watch(categoryRepositoryProvider).list();
  }

  Future<void> createMany(List<CategoryDraft> drafts) =>
      _write((repository) => repository.createMany(drafts));

  Future<void> edit(String id, CategoryDraft draft) =>
      _write((repository) => repository.update(id, draft));

  Future<void> reorder(Map<String, int> sortOrders) =>
      _write((repository) => repository.reorder(sortOrders));

  Future<void> setArchived(String id, bool archived) =>
      _write((repository) => repository.setArchived(id, archived));

  Future<void> delete(String id) =>
      _write((repository) => repository.delete(id));

  Future<void> _write(Future<void> Function(CategoryRepository) write) async {
    await write(ref.read(categoryRepositoryProvider));
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The write is saved. The failed reload stays in the provider's state,
      // so callers must not report it as a failed write.
    }
  }
}
