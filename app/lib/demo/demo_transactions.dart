import '../features/transactions/data/transaction_repository.dart';
import '../features/transactions/domain/transaction.dart';
import '../features/transactions/domain/transaction_draft.dart';
import 'demo_store.dart';

class DemoTransactionRepository implements TransactionRepository {
  const DemoTransactionRepository(this._store);

  final DemoStore _store;

  Map<String, Transaction> get _transactions => _store.transactions;

  @override
  Future<List<Transaction>> listBetween(DateTime from, DateTime to) async {
    final found = [
      for (final (index, transaction) in _transactions.values.indexed)
        if (!transaction.occurredAt.isBefore(from) &&
            transaction.occurredAt.isBefore(to))
          (index, transaction),
    ];
    found.sort((a, b) {
      final byTime = b.$2.occurredAt.compareTo(a.$2.occurredAt);
      return byTime != 0 ? byTime : b.$1.compareTo(a.$1);
    });
    return [for (final (_, transaction) in found) transaction];
  }

  @override
  Future<List<Transaction>> listAll() async =>
      [..._transactions.values]..sort((a, b) {
        final byTime = a.occurredAt.compareTo(b.occurredAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });

  @override
  Future<void> create(String id, TransactionDraft draft) async {
    final before = _transactions[id];
    if (before != null && before.type != draft.type) breakRule('DS304');
    _transactions[id] = _checked(id, draft, before);
  }

  @override
  Future<void> update(String id, TransactionDraft draft) async {
    final before = _transactions[id] ?? breakRule('P0002');
    // The type of a saved transaction never changes.
    _transactions[id] = _checked(id, draft.copyWith(type: before.type), before);
  }

  @override
  Future<void> delete(String id) async => _transactions.removeWhere(
    (_, transaction) =>
        transaction.id == id || transaction.relatedTransactionId == id,
  );

  /// The transaction that [draft] becomes, once every rule agrees. [before] is
  /// what it was: it may keep a wallet or category that is archived by now.
  Transaction _checked(String id, TransactionDraft draft, Transaction? before) {
    // The same cleaned values the real app sends.
    final values = draft.toUpdateParams(id);
    final lines = (values['p_lines']! as List).cast<Map<String, Object?>>();
    final isTransfer = draft.type == TransactionType.transfer;
    if (isTransfer) {
      if ((draft.transferAmount ?? 0) <= 0) breakRule('DS303');
    } else {
      if (lines.isEmpty) breakRule('DS301');
      if (lines.any((line) => (line['amount'] as int? ?? 0) <= 0)) {
        breakRule('DS303');
      }
    }

    final walletId = _wallet(draft.walletId, before?.walletId);
    final toWalletId = isTransfer
        ? _wallet(draft.toWalletId, before?.toWalletId)
        : null;
    if (walletId == toWalletId) breakRule('23514');

    final kept = {...?before?.lines.map((line) => line.categoryId)};
    for (final line in lines) {
      final category =
          _store.categories[line['category_id']] ?? breakRule('P0002');
      if (category.archived && !kept.contains(category.id)) breakRule('DS202');
      if (category.type != draft.type.categoryType) breakRule('DS203');
    }

    return Transaction(
      id: id,
      type: draft.type,
      walletId: walletId,
      toWalletId: toWalletId,
      occurredAt: draft.occurredAt,
      totalAmount: draft.total,
      merchantOrParty: values['p_merchant_or_party'] as String?,
      note: values['p_note'] as String?,
      lines: [
        for (final (index, line) in lines.indexed)
          TransactionLine(
            id: '$id-$index',
            categoryId: line['category_id']! as String,
            description: line['description'] as String?,
            amount: line['amount']! as int,
            sortOrder: index,
          ),
      ],
      source: before?.source ?? 'manual',
      relatedTransactionId: before?.relatedTransactionId,
      referenceNo: before?.referenceNo,
    );
  }

  /// [id], if that wallet may be used.
  String _wallet(String? id, String? before) {
    final wallet = _store.wallets[id] ?? breakRule('P0002');
    if (wallet.archived && wallet.id != before) breakRule('DS101');
    return wallet.id;
  }
}
