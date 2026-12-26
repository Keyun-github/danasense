import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../core/errors.dart';
import '../features/scan/data/scan_errors.dart';
import '../features/scan/data/scan_repository.dart';
import '../features/scan/domain/proof_draft.dart';
import '../features/scan/domain/receipt_draft.dart';
import '../features/scan/domain/scan_result.dart';
import '../features/transactions/domain/transaction.dart';
import 'demo_store.dart';
import 'demo_transactions.dart';

/// Opens readings that were prepared, without any AI, and records them with the
/// rules of the real app.
class DemoScanRepository implements ScanRepository {
  /// [prepared] are the photos the visitor can open; [delay] is how long reading
  /// seems to take.
  DemoScanRepository(
    this._store, {
    required this.prepared,
    this.delay = const Duration(seconds: 1),
  }) : _transactions = DemoTransactionRepository(_store);

  /// `DUPLICATE_WINDOW_MS` of the Edge Function.
  static const _duplicateWindow = Duration(minutes: 5);

  final DemoStore _store;
  final DemoTransactionRepository _transactions;

  /// Found by the photo itself, not by its bytes: lists are never equal.
  final Map<Uint8List, ScanResult> prepared;
  final Duration delay;

  @override
  Future<ScanResult> read(Uint8List jpeg, {Future<void>? cancel}) async {
    await Future.any([Future<void>.delayed(delay), ?cancel]);
    final scan = prepared[jpeg] ?? breakRule('P0002');
    return ScanResult(
      extractionId: const Uuid().v4(),
      kind: scan.kind,
      merchant: scan.merchant,
      occurredAt: scan.occurredAt,
      total: scan.total,
      tax: scan.tax,
      service: scan.service,
      discount: scan.discount,
      rounding: scan.rounding,
      items: scan.items,
      adminFee: scan.adminFee,
      reference: scan.reference,
      transfer: scan.transfer,
      warnings: _warnings(scan),
    );
  }

  /// As `validate.ts` warns about a payment that is recorded already.
  Set<String> _warnings(ScanResult scan) {
    final transactions = _store.transactions.values;
    final reference = _referenceKey(scan.reference);
    final sameReference = [
      for (final transaction in transactions)
        if (reference != null && transaction.referenceNo == reference)
          transaction.totalAmount,
    ];
    if (sameReference.contains(scan.total)) return const {'ALREADY_RECORDED'};
    final paidNearby = transactions.any(
      (transaction) =>
          transaction.type != TransactionType.income &&
          transaction.totalAmount == scan.total &&
          transaction.occurredAt.difference(scan.occurredAt!).abs() <=
              _duplicateWindow,
    );
    return {if (sameReference.isNotEmpty || paidNearby) 'POSSIBLE_DUPLICATE'};
  }

  @override
  Future<void> save(
    String id,
    String extractionId,
    ReceiptDraft receipt,
  ) async {
    await _transactions.create(id, receipt.toTransaction());
    _mark(id, (transaction) => transaction.copyWith(source: 'receipt'));
  }

  @override
  Future<void> saveProof(
    String id,
    String extractionId,
    ProofDraft proof,
  ) async {
    final earlier = {..._store.transactions};
    try {
      await _replaceProof(id, proof);
    } on AppFailure catch (failure) {
      _store.transactions
        ..clear()
        ..addAll(earlier);
      throw proofSaveFailure(failure);
    }
  }

  Future<void> _replaceProof(String id, ProofDraft proof) async {
    final source = proof.isBca ? 'bca_transfer' : 'qris';
    final reference = _referenceKey(proof.reference);
    // With what was saved before, also when that had another type.
    await _transactions.delete(id);
    if (reference != null &&
        _store.transactions.values.any(
          (transaction) => transaction.referenceNo == reference,
        )) {
      breakRule('23505');
    }
    await _transactions.create(id, proof.toTransaction());
    _mark(
      id,
      (transaction) =>
          transaction.copyWith(source: source, referenceNo: reference),
    );

    final fee = proof.toFeeTransaction();
    if (fee == null) return;
    final feeId = const Uuid().v4();
    await _transactions.create(feeId, fee);
    _mark(
      feeId,
      (transaction) =>
          transaction.copyWith(source: source, relatedTransactionId: id),
    );
    _store.adminFeeCategoryId = proof.feeCategoryId;
  }

  @override
  Future<String?> adminFeeCategory() async => _store.adminFeeCategoryId;

  void _mark(String id, Transaction Function(Transaction) change) =>
      _store.transactions.update(id, change);

  /// References are the same when only their spaces differ.
  static String? _referenceKey(String? reference) {
    final key = reference?.replaceAll(RegExp(r'\s'), '') ?? '';
    return key.isEmpty ? null : key;
  }
}
