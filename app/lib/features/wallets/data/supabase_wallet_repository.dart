import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors.dart';
import '../domain/wallet.dart';
import 'wallet_repository.dart';

/// RLS limits every query to the signed-in user.
class SupabaseWalletRepository implements WalletRepository {
  const SupabaseWalletRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Wallet>> list() => guardDb(() async {
    final rows = await _client.from('v_wallet_balances').select();
    return rows.map(Wallet.fromJson).toList();
  });

  @override
  Future<void> create(WalletDraft draft) =>
      guardDb(() => _client.from('wallets').insert(draft.toRow()));

  @override
  Future<void> update(String id, WalletDraft draft) =>
      guardDb(() => _client.from('wallets').update(draft.toRow()).eq('id', id));

  @override
  Future<void> setPrimary(String id) => guardDb(
    () => _client.rpc('set_primary_wallet', params: {'p_wallet_id': id}),
  );

  @override
  Future<void> setArchived(String id, bool archived) => guardDb(
    () => _client.from('wallets').update({'archived': archived}).eq('id', id),
  );

  @override
  Future<void> delete(String id) =>
      guardDb(() => _client.from('wallets').delete().eq('id', id));
}
