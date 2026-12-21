import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'solid_surface.dart';

/// A round icon button: a 44-dp solid circle inside a 48-dp touch target.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// The icon colour; defaults to ink.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox.square(
      dimension: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: 44,
            child: SolidSurface(
              color: colors.roundButton,
              bordered: false,
              shape: const CircleBorder(),
              child: const SizedBox.expand(),
            ),
          ),
          IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            color: color ?? colors.ink,
            icon: Icon(icon, size: 22),
            style: IconButton.styleFrom(fixedSize: const Size.square(48)),
          ),
        ],
      ),
    );
  }
}
