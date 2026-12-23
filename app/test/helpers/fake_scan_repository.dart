import 'dart:async';
import 'dart:typed_data';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/scan/data/scan_repository.dart';
import 'package:danasense/features/scan/domain/receipt_draft.dart';
import 'package:danasense/features/scan/domain/scan_result.dart';

import 'fake_transaction_repository.dart';
import 'receipts.dart';

/// In-memory [ScanRepository]. A saved receipt appears in [transactions].
class FakeScanRepository implements ScanRepository {
  FakeScanRepository({
    ScanResult? result,
    FakeTransactionRepository? transactions,
  }) : result = result ?? warungSari(),
       transactions = transactions ?? FakeTransactionRepository();

  /// What [read] answers.
  ScanResult result;
  final FakeTransactionRepository transactions;

  /// Every call, in order: `read:<bytes>` or `save:<id>:<extraction id>`.
  final List<String> calls = [];
  Uint8List? lastPhoto;
  ReceiptDraft? lastReceipt;

  /// How many reads were cancelled.
  int cancelled = 0;

  /// The next call throws this once.
  AppFailure? failNext;

  /// The next save is stored, but its reply never arrives.
  bool loseNextReply = false;

  /// Calls wait on this while it is set.
  Completer<void>? hold;

  Future<void> _call(String name) async {
    calls.add(name);
    if (hold != null) await hold!.future;
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  @override
  Future<ScanResult> read(Uint8List jpeg, {Future<void>? cancel}) async {
    lastPhoto = jpeg;
    unawaited(cancel?.then((_) => cancelled++));
    await _call('read:${jpeg.length}');
    return result;
  }

  @override
  Future<void> save(
    String id,
    String extractionId,
    ReceiptDraft receipt,
  ) async {
    lastReceipt = receipt;
    await _call('save:$id:$extractionId');
    await transactions.create(id, receipt.toTransaction());
    if (loseNextReply) {
      loseNextReply = false;
      throw const AppFailure('Tidak ada koneksi internet. Coba lagi.');
    }
  }
}
