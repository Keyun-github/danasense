import 'package:uuid/uuid.dart';

import '../core/dates.dart';
import '../features/wallets/data/wallet_repository.dart';
import '../features/wallets/domain/wallet.dart';
import 'demo_store.dart';

class DemoWalletRepository implements WalletRepository {
  const DemoWalletRepository(this._store);

  final DemoStore _store;

  Map<String, Wallet> get _wallets => _store.wallets;

  @override
  Future<List<Wallet>> list() async => _store.walletsWithBalance();

  @override
  Future<void> create(WalletDraft draft) async {
    final id = const Uuid().v4();
    _wallets[id] = _fill(
      Wallet(
        id: id,
        name: '',
        kind: draft.kind,
        isPrimary: !_wallets.values.any((wallet) => wallet.isPrimary),
        archived: false,
        openingBalance: 0,
        openingBalanceAt: draft.openingBalanceAt,
        balance: 0,
      ),
      draft,
    );
  }

  @override
  Future<void> update(String id, WalletDraft draft) async =>
      _change(id, (wallet) => _fill(wallet, draft));

  static Wallet _fill(Wallet wallet, WalletDraft draft) => wallet.copyWith(
    name: draft.name.trim(),
    kind: draft.kind,
    openingBalance: draft.openingBalance,
    openingBalanceAt: truncateToMinute(draft.openingBalanceAt),
  );

  @override
  Future<void> setPrimary(String id) async {
    final target = _wallets[id] ?? breakRule('P0002');
    if (target.archived) breakRule('DS102');
    _wallets.updateAll(
      (_, wallet) => wallet.copyWith(isPrimary: wallet.id == id),
    );
  }

  @override
  Future<void> setArchived(String id, bool archived) async =>
      _change(id, (wallet) {
        if (wallet.isPrimary && archived) breakRule('DS102');
        return wallet.copyWith(archived: archived);
      });

  @override
  Future<void> delete(String id) async {
    if (_wallets[id]?.isPrimary ?? false) breakRule('DS102');
    if (_store.transactions.values.any(
      (transaction) =>
          transaction.walletId == id || transaction.toWalletId == id,
    )) {
      breakRule('23503');
    }
    _wallets.remove(id);
  }

  void _change(String id, Wallet Function(Wallet wallet) change) {
    final wallet = _wallets[id];
    if (wallet != null) _wallets[id] = change(wallet);
  }
}
