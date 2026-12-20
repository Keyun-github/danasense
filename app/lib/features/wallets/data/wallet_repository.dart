import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../domain/wallet.dart';

/// Wallet storage. Every method throws [AppFailure] only.
abstract class WalletRepository {
  /// Every wallet with its balance, archived ones included.
  Future<List<Wallet>> list();

  Future<void> create(WalletDraft draft);
  Future<void> update(String id, WalletDraft draft);
  Future<void> setPrimary(String id);
  Future<void> setArchived(String id, bool archived);
  Future<void> delete(String id);
}

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) =>
      throw UnimplementedError('Override walletRepositoryProvider in main()'),
);
