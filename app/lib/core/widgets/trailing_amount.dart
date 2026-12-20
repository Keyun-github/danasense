import 'package:material_ui/material_ui.dart';

import '../theme/app_typography.dart';

/// An amount at the end of a list row. Shrinks huge amounts and large fonts
/// instead of pushing the name out of the row.
class TrailingAmount extends StatelessWidget {
  const TrailingAmount(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.4,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: AppTypography.money(Theme.of(context).textTheme.bodyLarge!)
              .copyWith(color: color),
        ),
      ),
    );
  }
}
