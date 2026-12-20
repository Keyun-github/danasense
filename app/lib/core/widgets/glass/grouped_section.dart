import 'package:material_ui/material_ui.dart';

import 'glass_surface.dart';

/// A frost box of rows with inset hairline separators between them.
class GroupedSection extends StatelessWidget {
  const GroupedSection({
    super.key,
    required this.children,
    this.separatorIndent = 16,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<Widget> children;
  final double separatorIndent;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: GlassSurface(
        level: GlassLevel.frost,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(height: 0.5, thickness: 0.5, indent: separatorIndent),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
