import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

/// The title of a page or dialog as screen readers expect it: a heading that
/// also names its route, so TalkBack announces it when the route opens, as
/// AppBar and AlertDialog titles do. Like AppBar, it does not name the route
/// on Apple platforms, where VoiceOver already lands on the title and would
/// read it twice.
class RouteTitle extends StatelessWidget {
  const RouteTitle({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      header: true,
      namesRoute: switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.macOS => null,
        _ => true,
      },
      child: child,
    );
  }
}
