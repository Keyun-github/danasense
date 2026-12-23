import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../domain/receipt_draft.dart';
import '../domain/scan_result.dart';

/// Reads receipts and records them. Every method throws [AppFailure] only.
abstract class ScanRepository {
  /// Reads a photo of a receipt. Completing [cancel] stops the request; what
  /// happens to the returned future after that does not matter.
  Future<ScanResult> read(Uint8List jpeg, {Future<void>? cancel});

  /// Records [receipt] as an expense. Safe to repeat with the same [id], also
  /// after a lost reply: the transaction saved earlier gets the new values.
  Future<void> save(String id, String extractionId, ReceiptDraft receipt);
}

final scanRepositoryProvider = Provider<ScanRepository>(
  (ref) =>
      throw UnimplementedError('Override scanRepositoryProvider in main()'),
);
