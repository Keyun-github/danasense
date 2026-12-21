import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/glass/glass_surface.dart';

/// The four main tabs with the floating glass bar.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: _LiftedInsets(child: shell),
      bottomNavigationBar: _GlassTabBar(shell: shell),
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

/// The floating bar never grows past this width (spec §4).
const double _kTabBarMaxWidth = 440;

class _GlassTabBar extends StatelessWidget {
  const _GlassTabBar({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kTabBarMaxWidth),
          child: GlassSurface(
            key: const ValueKey('glass-tab-bar'),
            level: GlassLevel.canvas,
            blur: true,
            floating: true,
            shape: const StadiumBorder(),
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              removeLeft: true,
              removeRight: true,
              // Labels stop growing at 130%, as on iOS: the capsule is fixed.
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: NavigationBar(
                  selectedIndex: shell.currentIndex,
                  onDestinationSelected: (index) => shell.goBranch(
                    index,
                    initialLocation: index == shell.currentIndex,
                  ),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: 'Beranda',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long_rounded),
                      label: 'Riwayat',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.category_outlined),
                      selectedIcon: Icon(Icons.category_rounded),
                      label: 'Kategori',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.account_balance_wallet_outlined),
                      selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                      label: 'Dompet',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
