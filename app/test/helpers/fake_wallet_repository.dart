import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/wallets/data/wallet_repository.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';

/// In-memory [WalletRepository] that records every write.
class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository({List<Wallet> initial = const []})
    : _wallets = [...initial];

  List<Wallet> _wallets;
  int _nextId = 1;

  /// Every write, in order, e.g. `create:BCA` or `setArchived:w1:true`.
  final List<String> calls = [];
  WalletDraft? lastDraft;

  /// The next write throws this once.
  AppFailure? failNext;

  /// [list] throws this while it is set.
  AppFailure? listError;

  /// Writes wait on this while it is set.
  Completer<void>? hold;

  /// [list] waits on this while it is set.
  Completer<void>? listHold;

  int listCalls = 0;

  /// What the database would compute after a transaction.
  void setBalance(String id, int balance) =>
      _change(id, (w) => w.copyWith(balance: balance));

  Future<void> _write(String call) async {
    calls.add(call);
    if (hold != null) await hold!.future;
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  void _change(String id, Wallet Function(Wallet w) change) =>
      _wallets = [for (final w in _wallets) w.id == id ? change(w) : w];

  @override
  Future<List<Wallet>> list() async {
    listCalls++;
    if (listHold != null) await listHold!.future;
    if (listError != null) throw listError!;
    return [..._wallets];
  }

  @override
  Future<void> create(WalletDraft draft) async {
    lastDraft = draft;
    await _write('create:${draft.name}');
    while (_wallets.any((w) => w.id == 'w$_nextId')) {
      _nextId++;
    }
    _wallets = [
      ..._wallets,
      Wallet(
        id: 'w$_nextId',
        name: draft.name,
        kind: draft.kind,
        isPrimary: !_wallets.any((w) => w.isPrimary && !w.archived),
        archived: false,
        openingBalance: draft.openingBalance,
        openingBalanceAt: draft.openingBalanceAt,
        balance: draft.openingBalance,
      ),
    ];
  }

  @override
  Future<void> update(String id, WalletDraft draft) async {
    lastDraft = draft;
    await _write('update:$id');
    _change(
      id,
      (w) => w.copyWith(
        name: draft.name,
        kind: draft.kind,
        openingBalance: draft.openingBalance,
        openingBalanceAt: draft.openingBalanceAt,
        balance: w.balance - w.openingBalance + draft.openingBalance,
      ),
    );
  }

  @override
  Future<void> setPrimary(String id) async {
    await _write('setPrimary:$id');
    _wallets = [for (final w in _wallets) w.copyWith(isPrimary: w.id == id)];
  }

  @override
  Future<void> setArchived(String id, bool archived) async {
    await _write('setArchived:$id:$archived');
    _change(id, (w) => w.copyWith(archived: archived));
  }

  @override
  Future<void> delete(String id) async {
    await _write('delete:$id');
    _wallets = [
      for (final w in _wallets)
        if (w.id != id) w,
    ];
  }
}
