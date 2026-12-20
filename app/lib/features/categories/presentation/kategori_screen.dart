import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/content_width.dart';
import '../../../core/widgets/feedback.dart';
import '../application/categories_controller.dart';
import '../domain/category.dart';
import '../domain/category_tree.dart';
import 'category_avatar.dart';

/// The category tree per type; archived categories are folded away.
class KategoriScreen extends ConsumerStatefulWidget {
  const KategoriScreen({super.key});

  @override
  ConsumerState<KategoriScreen> createState() => _KategoriScreenState();
}

class _KategoriScreenState extends ConsumerState<KategoriScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(
    length: CategoryType.values.length,
    vsync: this,
  );

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesProvider).value ?? const <Category>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori'),
        actions: [
          IconButton(
            tooltip: 'Tambah dari template',
            icon: const Icon(Icons.playlist_add),
            onPressed: () => context.push(Routes.kategoriTemplate),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [for (final type in CategoryType.values) Tab(text: type.label)],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Every tab stays alive, so the shared default tag would clash.
        heroTag: null,
        onPressed: () => context.push(
          Routes.kategoriBaruFor(CategoryType.values[_tabs.index]),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Kategori baru'),
      ),
      body: ContentWidth(
        child: TabBarView(
          controller: _tabs,
          children: [
            for (final type in CategoryType.values)
              _CategoryList(all: all, type: type),
          ],
        ),
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.all, required this.type});

  final List<Category> all;
  final CategoryType type;

  @override
  Widget build(BuildContext context) {
    final archived = archivedOf(all, type);
    return ListView(
      // Keeps the last row clear of the floating button.
      padding: EdgeInsets.only(
        bottom: 88 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        for (final row in activeTree(all, type))
          _CategoryTile(all: all, category: row.category, row: row),
        if (archived.isNotEmpty)
          ExpansionTile(
            title: Text('Diarsipkan (${archived.length})'),
            children: [
              for (final category in archived)
                _CategoryTile(all: all, category: category),
            ],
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

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({required this.all, required this.category, this.row});

  final List<Category> all;
  final Category category;

  /// Place in the tree; null for an archived category.
  final CategoryRow? row;

  void _edit(BuildContext context) =>
      context.push(Routes.kategoriUbah(category.id));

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
        _edit(context);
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

  String? get _archivedParentLabel {
    if (row != null || category.parentId == null) return null;
    final parent = all.where((c) => c.id == category.parentId).firstOrNull;
    return parent == null ? null : 'Sub dari ${parent.name}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = this.row;
    final subtitle = _archivedParentLabel;
    final actions = row == null
        ? const [_CategoryAction.restore, _CategoryAction.delete]
        : const [
            _CategoryAction.edit,
            _CategoryAction.moveUp,
            _CategoryAction.moveDown,
            _CategoryAction.archive,
            _CategoryAction.delete,
          ];
    return ListTile(
      contentPadding: EdgeInsets.only(
        left: 16 + 32.0 * (row?.depth ?? 0),
        right: 4,
      ),
      leading: CategoryAvatar(icon: category.icon, color: category.color),
      title: Text(category.name),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: PopupMenuButton<_CategoryAction>(
        key: Key('category-menu-${category.id}'),
        onSelected: (action) => _run(context, ref, action),
        itemBuilder: (context) => [
          for (final action in actions)
            PopupMenuItem(
              value: action,
              enabled: switch (action) {
                _CategoryAction.moveUp => !row!.isFirst,
                _CategoryAction.moveDown => !row!.isLast,
                _ => true,
              },
              child: Text(action.label),
            ),
        ],
      ),
      onTap: row == null ? null : () => _edit(context),
    );
  }
}
