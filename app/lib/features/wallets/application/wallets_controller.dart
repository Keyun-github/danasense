import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/current_user.dart';
import '../data/wallet_repository.dart';
import '../domain/wallet.dart';

final walletsProvider = AsyncNotifierProvider<WalletsController, List<Wallet>>(
  WalletsController.new,
);

/// Every wallet of the signed-in user, archived ones included. Writes throw
/// `AppFailure` when they are rejected and leave the list as it was.
class WalletsController extends AsyncNotifier<List<Wallet>> {
  @override
  Future<List<Wallet>> build() async {
    if (ref.watch(currentUserIdProvider) == null) return const [];
    return ref.watch(walletRepositoryProvider).list();
  }

  Future<void> create(WalletDraft draft) =>
      _write((repository) => repository.create(draft));

  Future<void> edit(String id, WalletDraft draft) =>
      _write((repository) => repository.update(id, draft));

  Future<void> setPrimary(String id) =>
      _write((repository) => repository.setPrimary(id));

  Future<void> setArchived(String id, bool archived) =>
      _write((repository) => repository.setArchived(id, archived));

  Future<void> delete(String id) =>
      _write((repository) => repository.delete(id));

  /// Fetches the list again. When that fails it throws and the list stays as it
  /// was, unlike `invalidate`, which would replace it with the error.
  Future<void> reload() async {
    final userId = ref.read(currentUserIdProvider);
    final wallets = await ref.read(walletRepositoryProvider).list();
    if (!ref.mounted || ref.read(currentUserIdProvider) != userId) return;
    state = AsyncData(wallets);
  }

  Future<void> _write(Future<void> Function(WalletRepository) write) async {
    await write(ref.read(walletRepositoryProvider));
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The write is saved. The failed reload stays in the provider's state,
      // so callers must not report it as a failed write.
    }
  }
}
