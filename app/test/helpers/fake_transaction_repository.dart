import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/transactions/data/transaction_repository.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/domain/transaction_draft.dart';

/// In-memory [TransactionRepository] that records every write. It does not
/// touch wallet balances: set those on the fake wallets.
class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository({List<Transaction> initial = const []})
    : stored = [...initial];

  List<Transaction> stored;

  /// Every write, in order, e.g. `create:<id>` or `delete:t1`.
  final List<String> calls = [];
  String? lastId;
  TransactionDraft? lastDraft;

  /// The next write throws this once.
  AppFailure? failNext;

  /// The next write is saved, but its reply never arrives.
  bool loseNextReply = false;

  /// [listBetween] and [expenseTotalBetween] throw these while they are set.
  AppFailure? listError;
  AppFailure? expenseError;

  /// Writes wait on this while it is set.
  Completer<void>? hold;

  /// Reads wait on this while it is set.
  Completer<void>? holdReads;

  Future<void> _write(String call, void Function() save) async {
    calls.add(call);
    if (hold != null) await hold!.future;
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
    save();
    if (loseNextReply) {
      loseNextReply = false;
      throw const AppFailure('Tidak ada koneksi internet. Coba lagi.');
    }
  }

  List<Transaction> _between(DateTime from, DateTime to) => [
    for (final t in stored)
      if (!t.occurredAt.isBefore(from) && t.occurredAt.isBefore(to)) t,
  ];

  @override
  Future<List<Transaction>> listBetween(DateTime from, DateTime to) async {
    if (holdReads != null) await holdReads!.future;
    if (listError != null) throw listError!;
    return _between(from, to)
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  }

  @override
  Future<int> expenseTotalBetween(DateTime from, DateTime to) async {
    if (holdReads != null) await holdReads!.future;
    if (expenseError != null) throw expenseError!;
    return _between(from, to)
        .where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (sum, t) => sum + t.totalAmount);
  }

  @override
  Future<void> create(String id, TransactionDraft draft) {
    lastId = id;
    lastDraft = draft;
    return _write('create:$id', () => _put(id, draft));
  }

  @override
  Future<void> update(String id, TransactionDraft draft) {
    lastId = id;
    lastDraft = draft;
    return _write('update:$id', () => _put(id, draft));
  }

  @override
  Future<void> delete(String id) => _write(
    'delete:$id',
    () => stored = [
      for (final t in stored)
        if (t.id != id) t,
    ],
  );

  /// Like the database: a known id is replaced, never added twice.
  void _put(String id, TransactionDraft draft) {
    final isTransfer = draft.type == TransactionType.transfer;
    stored = [
      for (final t in stored)
        if (t.id != id) t,
      Transaction(
        id: id,
        type: draft.type,
        walletId: draft.walletId!,
        toWalletId: isTransfer ? draft.toWalletId : null,
        occurredAt: draft.occurredAt,
        totalAmount: draft.total,
        merchantOrParty: draft.merchant.isEmpty ? null : draft.merchant,
        note: draft.note.isEmpty ? null : draft.note,
        lines: [
          if (!isTransfer)
            for (final (index, line) in draft.lines.indexed)
              TransactionLine(
                id: '$id-$index',
                categoryId: line.categoryId!,
                description: line.description.isEmpty ? null : line.description,
                amount: line.amount!,
                sortOrder: index,
              ),
        ],
      ),
    ];
  }
}
