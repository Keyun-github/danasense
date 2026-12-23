import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'solid_surface.dart';

/// A cell of a sheet form (spec §7 item 9): rows on a solid cell fill, radius
/// 22, no border, with inset 1-dp separators between them.
class FormCell extends StatelessWidget {
  const FormCell({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // High contrast: the firm colour for separators (spec §9).
    final line = MediaQuery.highContrastOf(context)
        ? colors.firmBorder
        : colors.separator;
    return SolidSurface(
      color: colors.sheetCell,
      bordered: false,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
      // Ink paints on the cell, not under its fill.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0)
                Divider(height: 1, thickness: 1, color: line, indent: 16),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// The space around the text of a field in a [FieldBox].
const EdgeInsets fieldBoxPadding = EdgeInsets.fromLTRB(10, 8, 10, 8);

/// A box for one field of several that share a [FormCell], so that it is plain
/// where each one starts and ends. The field inside draws no border of its own:
/// use [cellFieldDecoration].
class FieldBox extends StatelessWidget {
  const FieldBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SolidSurface(
      color: colors.canvas,
      borderColor: colors.chipBorder,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
      child: child,
    );
  }
}

/// A text field inside a [FormCell] has neither border nor fill: the cell is
/// its background. Every border state is cleared, because the theme's
/// outlined borders would float the label onto the cell's edge.
InputDecoration cellFieldDecoration({
  String? labelText,
  String? hintText,
  String? prefixText,
  String? errorText,
  String? counterText,
  bool isDense = false,
  EdgeInsetsGeometry? contentPadding,
  FloatingLabelBehavior? floatingLabelBehavior,
}) => InputDecoration(
  labelText: labelText,
  hintText: hintText,
  prefixText: prefixText,
  errorText: errorText,
  counterText: counterText,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  filled: false,
  isDense: isDense,
  contentPadding: contentPadding,
  floatingLabelBehavior: floatingLabelBehavior,
);
