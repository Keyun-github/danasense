import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/solid/round_icon_button.dart';

/// Shows [photo] on the whole screen, to compare with what the AI read. It can
/// be zoomed and moved. [label] is for a screen reader.
Future<void> showReceiptPhoto(
  BuildContext context,
  Uint8List photo, {
  required String label,
}) {
  final duration = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 200);
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (context, _, _) => _PhotoPage(photo, label),
    ),
  );
}

class _PhotoPage extends StatelessWidget {
  const _PhotoPage(this.photo, this.label);

  final Uint8List photo;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 8,
                child: Image.memory(photo, semanticLabel: label),
              ),
            ),
            PositionedDirectional(
              top: 8,
              start: 8,
              child: RoundIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Tutup',
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
