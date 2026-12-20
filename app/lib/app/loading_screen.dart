import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/errors.dart';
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
                spacing: 16,
                children: error == null
                    ? const [CircularProgressIndicator(), Text('Memuat data…')]
                    : _failure(context, ref, AppFailure.from(error)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _failure(
    BuildContext context,
    WidgetRef ref,
    AppFailure failure,
  ) => [
    Text('Gagal memuat data', style: Theme.of(context).textTheme.titleLarge),
    Text(failure.message, textAlign: TextAlign.center),
    FilledButton(
      onPressed: () => ref
        ..invalidate(walletsProvider)
        ..invalidate(categoriesProvider),
      child: const Text('Coba lagi'),
    ),
    TextButton(
      key: const Key('sign-out'),
      onPressed: () => ref.read(authRepositoryProvider).signOut(),
      child: const Text('Keluar'),
    ),
  ];
}
