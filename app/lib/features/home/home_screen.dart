import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/setup_status.dart';
import '../../core/widgets/content_width.dart';
import '../auth/data/auth_repository.dart';
import '../auth/presentation/sign_out_button.dart';
import 'scan_gate.dart';

/// "Beranda". Wallet balances, monthly spending and the Tambah button arrive
/// with transactions (Phase 3 Part 3).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(authRepositoryProvider).currentEmail;
    final status = ref.watch(setupStatusProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: const [SignOutButton()],
      ),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('Masuk sebagai ${email ?? '-'}', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            if (status != null) Center(child: ScanGate(status: status)),
          ],
        ),
      ),
    );
  }
}
