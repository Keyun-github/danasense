import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/setup_status.dart';

/// The Scan button. Locked until there is an active wallet and an active
/// expense category (decision D3).
class ScanGate extends StatelessWidget {
  const ScanGate({super.key, required this.status});

  final SetupStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, label, onPressed) = switch (status) {
      SetupStatus(hasActiveWallet: false) => (
        Icons.lock_outline,
        'Buat dompet dulu',
        () => context.push(Routes.dompetBaru),
      ),
      SetupStatus(hasActiveExpenseCategory: false) => (
        Icons.lock_outline,
        'Buat kategori dulu',
        () => context.go(Routes.kategori),
      ),
      _ => (
        Icons.document_scanner,
        'Scan',
        () => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Segera hadir'))),
      ),
    };
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}
