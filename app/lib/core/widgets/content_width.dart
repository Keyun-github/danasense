import 'package:material_ui/material_ui.dart';

const double kMaxContentWidth = 720;

/// Keeps a screen's content readable on wide displays: at most
/// [kMaxContentWidth] wide and horizontally centered.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
