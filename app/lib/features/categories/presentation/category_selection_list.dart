import 'package:material_ui/material_ui.dart';

import '../domain/category.dart';
import '../domain/category_selection.dart';
import 'category_avatar.dart';

/// The tickable categories, grouped by type with subs below their parent.
class CategorySelectionList extends StatelessWidget {
  const CategorySelectionList({
    super.key,
    required this.selection,
    required this.onToggle,
  });

  final CategorySelection selection;
  final ValueChanged<String> onToggle;

  Widget _tile(SelectableCategory node, {required bool indented}) {
    final parentName = node.existingParentName;
    return CheckboxListTile(
      key: Key('select-${node.key}'),
      contentPadding: EdgeInsets.only(left: indented ? 48 : 16, right: 16),
      secondary: CategoryAvatar(icon: node.icon, color: node.color),
      title: Text(node.name),
      subtitle: parentName == null ? null : Text('Sub dari $parentName'),
      value: node.checked,
      onChanged: (_) => onToggle(node.key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sections = <Widget>[];
    for (final type in CategoryType.values) {
      final nodes = selection.nodes.where((n) => n.type == type);
      if (nodes.isEmpty) continue;
      sections.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            type.label,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
      for (final node in nodes.where((n) => n.parentKey == null)) {
        sections.add(_tile(node, indented: false));
        for (final sub in nodes.where((n) => n.parentKey == node.key)) {
          sections.add(_tile(sub, indented: true));
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: sections,
    );
  }
}
