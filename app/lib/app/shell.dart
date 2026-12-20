import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The four main tabs with the bottom bar.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Riwayat',
          ),
          NavigationDestination(icon: Icon(Icons.category), label: 'Kategori'),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet),
            label: 'Dompet',
          ),
        ],
      ),
    );
  }
}
