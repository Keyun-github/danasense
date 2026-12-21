import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../solid/solid_surface.dart';

/// A round icon button: a 44-dp solid circle inside a 48-dp touch target.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: 44,
            child: SolidSurface(
              color: AppColors.of(context).roundButton,
              bordered: false,
              shape: const CircleBorder(),
              child: const SizedBox.expand(),
            ),
          ),
          IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(icon, size: 22),
            style: IconButton.styleFrom(fixedSize: const Size.square(48)),
          ),
        ],
      ),
    );
  }
}
