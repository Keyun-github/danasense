import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/setup_status.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// The Scan button. Locked until there is an active wallet and an active
/// expense category (decision D3). It is drawn for the black balance card.
class ScanGate extends StatelessWidget {
  const ScanGate({super.key, required this.status});

  final SetupStatus status;

  /// The button's text for [status].
  static String labelOf(SetupStatus status) => switch (status) {
    SetupStatus(hasActiveWallet: false) => 'Buat dompet dulu',
    SetupStatus(hasActiveExpenseCategory: false) => 'Buat kategori dulu',
    _ => 'Scan',
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (icon, onPressed) = switch (status) {
      SetupStatus(hasActiveWallet: false) => (
        Icons.lock_outline,
        () => context.push(Routes.dompetBaru),
      ),
      SetupStatus(hasActiveExpenseCategory: false) => (
        Icons.lock_outline,
        () => context.go(Routes.kategori),
      ),
      _ => (
        Icons.document_scanner,
        () => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Segera hadir'))),
      ),
    };
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(labelOf(status)),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: const StadiumBorder(),
        backgroundColor: colors.heroButton,
        foregroundColor: colors.onHero,
        textStyle: AppTypography.button,
      ),
    );
  }
}
