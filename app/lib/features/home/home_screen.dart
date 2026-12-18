import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/data/auth_repository.dart';

/// Phase 1 placeholder for "Beranda". Wallet balances, monthly spending and
/// the Scan button arrive in later phases.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authRepositoryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [
          IconButton(
            key: const Key('sign-out'),
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => auth.signOut(),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Masuk sebagai ${auth.currentEmail ?? '-'}',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
