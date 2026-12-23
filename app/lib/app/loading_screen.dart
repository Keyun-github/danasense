import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/errors.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/content_width.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/categories/application/categories_controller.dart';
import '../features/wallets/application/wallets_controller.dart';
import 'setup_status.dart';

/// Shown until the user's wallets and categories are known. The router leaves
/// it by itself once they are.
class LoadingScreen extends ConsumerWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(setupStatusProvider);
    final error = setup.isLoading ? null : setup.error;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ContentWidth(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: error == null
                    ? _loading(context)
                    : _failure(context, ref, AppFailure.from(error)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _loading(BuildContext context) => [
    const SizedBox.square(
      dimension: 28,
      child: CircularProgressIndicator(strokeWidth: 2),
    ),
    const SizedBox(height: 12),
    Text(
      'Memuat data…',
      textAlign: TextAlign.center,
      style: AppTypography.caption.copyWith(color: AppColors.of(context).ink2),
    ),
  ];

  List<Widget> _failure(
    BuildContext context,
    WidgetRef ref,
    AppFailure failure,
  ) {
    final c = AppColors.of(context);
    return [
      Text(
        'Gagal memuat data',
        textAlign: TextAlign.center,
        style: AppTypography.sheetTitle.copyWith(color: c.ink),
      ),
      const SizedBox(height: 8),
      Text(
        failure.message,
        textAlign: TextAlign.center,
        style: AppTypography.body.copyWith(color: c.ink2),
      ),
      const SizedBox(height: 24),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
        onPressed: () => ref
          ..invalidate(walletsProvider)
          ..invalidate(categoriesProvider),
        child: const Text('Coba lagi'),
      ),
      const SizedBox(height: 16),
      TextButton(
        key: const Key('sign-out'),
        onPressed: () => ref.read(authRepositoryProvider).signOut(),
        child: const Text('Keluar'),
      ),
    ];
  }
}
