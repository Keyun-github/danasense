import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'floating_tab_bar.dart';

/// The four main tabs with the floating glass bar.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: _LiftedInsets(child: shell),
      bottomNavigationBar: FloatingTabBar(
        currentIndex: shell.currentIndex,
        onSelect: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}

/// Raises `viewPadding.bottom` to `padding.bottom`. Inner Scaffolds place
/// their FAB from `viewPadding`, so this lifts it above the floating bar.
class _LiftedInsets extends StatelessWidget {
  const _LiftedInsets({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        viewPadding: media.viewPadding.copyWith(bottom: media.padding.bottom),
      ),
      child: child,
    );
  }
}
