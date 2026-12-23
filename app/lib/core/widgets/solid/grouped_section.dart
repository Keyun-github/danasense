import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'solid_surface.dart';

/// A solid card of rows with inset 1-dp separators between them.
class GroupedSection extends StatelessWidget {
  const GroupedSection({
    super.key,
    required this.children,
    this.separatorIndent = 16,
    this.separatorIndentFor,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<Widget> children;
  final double separatorIndent;

  /// The indent of the separator above `children[index]` (index >= 1);
  /// overrides [separatorIndent].
  final double Function(int index)? separatorIndentFor;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // High contrast: the firm colour for separators (spec §9).
    final line = MediaQuery.highContrastOf(context)
        ? colors.firmBorder
        : colors.separator;
    return Padding(
      padding: margin,
      child: SolidSurface(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: line,
                    indent: separatorIndentFor?.call(i) ?? separatorIndent,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
