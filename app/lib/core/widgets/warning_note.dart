import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Something the user should check: an icon and [text] on the warning fill, so
/// it never depends on colour alone.
class WarningNote extends StatelessWidget {
  const WarningNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = AppTypography.caption.copyWith(color: colors.warning);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.warningFill,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            // As tall as the first line, so the icon stays beside it.
            SizedBox(
              height: MediaQuery.textScalerOf(context)
                  .scale(style.fontSize! * style.height!),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: colors.warning,
              ),
            ),
            Flexible(child: Text(text, style: style)),
          ],
        ),
      ),
    );
  }
}
