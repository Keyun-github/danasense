import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/glass_menu.dart';
import '../../../core/widgets/glass/large_title_scaffold.dart';
import '../../../core/widgets/solid/archived_section.dart';
import '../../../core/widgets/solid/grouped_section.dart';
import '../../../core/widgets/solid/pill_segmented.dart';
import '../../../core/widgets/solid/round_icon_button.dart';
import '../application/categories_controller.dart';
import '../domain/category.dart';
import '../domain/category_tree.dart';
import 'category_avatar.dart';

/// Separators start under the category name, past the circle.
const _separatorIndent = 70.0;

/// How far a sub category sits to the right of its parent.
const _depthIndent = 32.0;

/// The category tree per type; archived categories are folded away.
class KategoriScreen extends ConsumerStatefulWidget {
  const KategoriScreen({super.key});

  @override
  ConsumerState<KategoriScreen> createState() => _KategoriScreenState();
}

class _KategoriScreenState extends ConsumerState<KategoriScreen> {
  CategoryType _type = CategoryType.expense;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesProvider).value ?? const <Category>[];
    final tree = activeTree(all, _type);
    final archived = archivedOf(all, _type);

    return LargeTitleScaffold(
      title: 'Kategori',
      actions: [
        RoundIconButton(
          icon: Icons.playlist_add_rounded,
          tooltip: 'Tambah dari template',
          onPressed: () => context.push(Routes.kategoriTemplate),
        ),
        RoundIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Kategori baru',
          onPressed: () => context.push(Routes.kategoriBaruFor(_type)),
        ),
      ],
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          // One box, so the archive stays open when scrolled out of view.
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PillSegmented<CategoryType>(
                  segments: [
                    for (final type in CategoryType.values)
                      ButtonSegment(value: type, label: Text(type.label)),
                  ],
                  selected: _type,
                  onChanged: (type) => setState(() => _type = type),
                ),
                if (tree.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  GroupedSection(
                    margin: EdgeInsets.zero,
                    separatorIndentFor: (i) =>
                        _separatorIndent + _depthIndent * tree[i].depth,
                    children: [
                      for (final row in tree)
                        _CategoryRow(
                          key: ValueKey(row.category.id),
                          all: all,
                          category: row.category,
                          row: row,
                        ),
                    ],
                  ),
                ],
                if (archived.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ArchivedSection(
                    // Each type has its own archive, closed at first.
                    key: ValueKey(_type),
                    count: archived.length,
                    separatorIndent: _separatorIndent,
                    children: [
                      for (final category in archived)
                        _CategoryRow(
                          key: ValueKey(category.id),
                          all: all,
                          category: category,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

enum _CategoryAction {
  edit('Ubah'),
  moveUp('Pindah ke atas'),
  moveDown('Pindah ke bawah'),
  archive('Arsipkan'),
  restore('Pulihkan'),
  delete('Hapus');

  const _CategoryAction(this.label);
  final String label;
}

/// A category in a list card; an active one opens its form when tapped.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    super.key,
    required this.all,
    required this.category,
    this.row,
  });

  final List<Category> all;
  final Category category;

  /// Place in the tree; null for an archived category.
  final CategoryRow? row;

  String? get _archivedParentLabel {
    if (row != null || category.parentId == null) return null;
    final parent = all.where((c) => c.id == category.parentId).firstOrNull;
    return parent == null ? null : 'Sub dari ${parent.name}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final row = this.row;
    final parentLabel = _archivedParentLabel;

    Widget content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16 + _depthIndent * (row?.depth ?? 0),
          12,
          0,
          12,
        ),
        child: Row(
          spacing: 14,
          children: [
            CategoryAvatar(icon: category.icon, color: category.color),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.rowTitle.copyWith(color: colors.ink),
                  ),
                  if (parentLabel != null)
                    Text(
                      parentLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(color: colors.ink2),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (row != null) {
      content = MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: () => context.push(Routes.kategoriUbah(category.id)),
            child: content,
          ),
        ),
      );
    }
    return Padding(
      // The menu button's own inset makes up the rest of the 16 dp.
      padding: const EdgeInsets.only(right: 4),
      child: Row(
        spacing: 4,
        children: [
          Expanded(child: content),
          _CategoryMenuButton(all: all, category: category, row: row),
        ],
      ),
    );
  }
}

/// The "⋯" button of a category row and the glass menu it opens.
class _CategoryMenuButton extends ConsumerWidget {
  const _CategoryMenuButton({
    required this.all,
    required this.category,
    required this.row,
  });

  final List<Category> all;
  final Category category;
  final CategoryRow? row;

  List<_CategoryAction> get _actions => row == null
      ? const [_CategoryAction.restore, _CategoryAction.delete]
      : const [
          _CategoryAction.edit,
          _CategoryAction.moveUp,
          _CategoryAction.moveDown,
          _CategoryAction.archive,
          _CategoryAction.delete,
        ];

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final box = context.findRenderObject()! as RenderBox;
    final action = await showGlassMenu<_CategoryAction>(
      context,
      anchor: box.localToGlobal(Offset.zero) & box.size,
      header: _MenuHeader(category),
      items: [
        for (final action in _actions)
          GlassMenuItem(
            value: action,
            label: action.label,
            enabled: switch (action) {
              _CategoryAction.moveUp => !row!.isFirst,
              _CategoryAction.moveDown => !row!.isLast,
              _ => true,
            },
            destructive: action == _CategoryAction.delete,
          ),
      ],
    );
    if (action == null || !context.mounted) return;
    await _run(context, ref, action);
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    _CategoryAction action,
  ) async {
    final controller = ref.read(categoriesProvider.notifier);
    Future<void> archive() => controller.setArchived(category.id, true);
    Future<void> move(int delta) => runOrExplain(
      context,
      () => controller.reorder(reorderSiblings(all, category.id, delta)),
    );

    switch (action) {
      case _CategoryAction.edit:
        context.push(Routes.kategoriUbah(category.id));
      case _CategoryAction.moveUp:
        await move(-1);
      case _CategoryAction.moveDown:
        await move(1);
      case _CategoryAction.archive:
        await runOrExplain(context, archive);
      case _CategoryAction.restore:
        await runOrExplain(
          context,
          () => controller.setArchived(category.id, false),
        );
      case _CategoryAction.delete:
        await confirmDelete(
          context,
          title: 'Hapus kategori?',
          message: 'Kategori "${category.name}" akan dihapus.',
          inUseMessage: 'Kategori ini sudah dipakai. Arsipkan saja?',
          delete: () => controller.delete(category.id),
          archive: archive,
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      key: Key('category-menu-${category.id}'),
      tooltip: MaterialLocalizations.of(context).showMenuTooltip,
      icon: const Icon(Icons.more_horiz_rounded, size: 22),
      color: AppColors.of(context).ink2,
      onPressed: () => _open(context, ref),
    );
  }
}

class _MenuHeader extends StatelessWidget {
  const _MenuHeader(this.category);

  final Category category;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Text(
        category.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.rowTitle.copyWith(
          color: AppColors.of(context).ink,
        ),
      ),
    );
  }
}
