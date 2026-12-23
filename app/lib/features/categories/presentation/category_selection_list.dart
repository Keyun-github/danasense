import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/solid/grouped_section.dart';
import '../domain/category.dart';
import '../domain/category_selection.dart';
import 'category_avatar.dart';

/// Separators start under the category name, past the circle.
const _separatorIndent = 70.0;

/// How far a sub category sits to the right of its parent.
const _depthIndent = 32.0;

/// The tickable categories, one card per type with subs below their parent.
class CategorySelectionList extends StatelessWidget {
  const CategorySelectionList({
    super.key,
    required this.selection,
    required this.onToggle,
  });

  final CategorySelection selection;
  final ValueChanged<String> onToggle;

  Widget _tile(
    AppColors colors,
    SelectableCategory node, {
    required int depth,
  }) {
    final parentName = node.existingParentName;
    return CheckboxListTile(
      key: Key('select-${node.key}'),
      contentPadding: EdgeInsetsDirectional.only(
        start: 16 + _depthIndent * depth,
        end: 12,
      ),
      minTileHeight: 68,
      // The same gap between circle and name as on Kategori.
      horizontalTitleGap: 14,
      secondary: CategoryAvatar(icon: node.icon, color: node.color),
      title: Text(
        node.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.rowTitle.copyWith(color: colors.ink),
      ),
      subtitle: parentName == null
          ? null
          : Text(
              'Sub dari $parentName',
              style: AppTypography.caption.copyWith(color: colors.ink2),
            ),
      value: node.checked,
      onChanged: (_) => onToggle(node.key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final sections = <Widget>[];
    for (final type in CategoryType.values) {
      final nodes = selection.nodes.where((n) => n.type == type);
      if (nodes.isEmpty) continue;
      final rows = [
        for (final node in nodes.where((n) => n.parentKey == null)) ...[
          (node: node, depth: 0),
          for (final sub in nodes.where((n) => n.parentKey == node.key))
            (node: sub, depth: 1),
        ],
      ];
      sections
        ..add(
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(
              type.label,
              style: AppTypography.section.copyWith(color: colors.ink),
            ),
          ),
        )
        ..add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GroupedSection(
              margin: EdgeInsets.zero,
              separatorIndentFor: (i) =>
                  _separatorIndent + _depthIndent * rows[i].depth,
              children: [
                for (final row in rows)
                  _tile(colors, row.node, depth: row.depth),
              ],
            ),
          ),
        );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: sections,
    );
  }
}
