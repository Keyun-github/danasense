import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// The canvas with the two-tone gradient glow at the top (spec §6.2).
/// The gradient stays put while the content scrolls.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  /// Fades the glows out to the canvas (spec §6.2).
  @visibleForTesting
  static const fadeMask = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
    stops: [0, 0.45, 1],
  );

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: colors.canvas),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 520,
          child: RepaintBoundary(
            child: IgnorePointer(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => fadeMask.createShader(rect),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.7, -1.0),
                          radius: 1.1,
                          colors: [
                            colors.gradientA,
                            colors.gradientA.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.8, -0.9),
                          radius: 1.0,
                          colors: [
                            colors.gradientB,
                            colors.gradientB.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
