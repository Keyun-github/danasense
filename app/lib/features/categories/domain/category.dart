import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';
part 'category.g.dart';

enum CategoryType {
  expense('Pengeluaran'),
  income('Pemasukan');

  const CategoryType(this.label);
  final String label;
}

/// A row of the `categories` table. At most two levels: a parent and its subs.
@Freezed(toJson: false)
abstract class Category with _$Category {
  const factory Category({
    required String id,
    required String? parentId,
    required String name,
    required CategoryType type,
    required String? icon,
    required String? color,
    required int sortOrder,
    required bool archived,
  }) = _Category;

  factory Category.fromJson(Map<String, Object?> json) =>
      _$CategoryFromJson(json);
}

@Freezed(toJson: false, fromJson: false)
abstract class CategoryDraft with _$CategoryDraft {
  const factory CategoryDraft({
    /// Set when another draft in the same batch refers to this one.
    String? id,
    required String name,
    required CategoryType type,
    String? parentId,
    required String icon,
    required String color,
    required int sortOrder,
  }) = _CategoryDraft;

  const CategoryDraft._();

  Map<String, Object?> toInsertRow() => {
    'id': ?id,
    'type': type.name,
    ...toUpdateRow(),
  };

  /// The type of an existing category is never changed by the app.
  Map<String, Object?> toUpdateRow() => {
    'name': name.trim(),
    'parent_id': parentId,
    'icon': icon,
    'color': color,
    'sort_order': sortOrder,
  };
}
