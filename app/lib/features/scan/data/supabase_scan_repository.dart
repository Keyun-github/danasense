import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors.dart';
import '../domain/receipt_draft.dart';
import '../domain/scan_result.dart';
import 'scan_errors.dart';
import 'scan_repository.dart';

/// The AI's key stays on the server: this app only talks to the
/// `extract-document` function, as the signed-in user.
class SupabaseScanRepository implements ScanRepository {
  const SupabaseScanRepository(
    this._client, {
    this.readTimeout = defaultReadTimeout,
    this.saveTimeout = defaultSaveTimeout,
  });

  static const defaultReadTimeout = Duration(seconds: 60);
  static const defaultSaveTimeout = Duration(seconds: 30);

  final SupabaseClient _client;
  final Duration readTimeout;
  final Duration saveTimeout;

  @override
  Future<ScanResult> read(Uint8List jpeg, {Future<void>? cancel}) => _send(
    (abort) async {
      final response = await _client.functions.invoke(
        'extract-document',
        body: {
          'image_base64': base64Encode(jpeg),
          'mime_type': 'image/jpeg',
          'doc_type_hint': 'receipt',
        },
        abortSignal: abort,
      );
      return ScanResult.fromJson(response.data as Map<String, Object?>);
    },
    timeout: readTimeout,
    cancel: cancel,
    explain: readFailure,
  );

  @override
  Future<void> save(String id, String extractionId, ReceiptDraft receipt) =>
      _send(
        (abort) => _client
            .rpc<void>(
              'save_receipt_transaction',
              params: receipt.toSaveParams(id, extractionId),
            )
            .abortSignal(abort),
        timeout: saveTimeout,
        explain: saveFailure,
      );

  /// Runs [call] for at most [timeout]. Its request is stopped when the time is
  /// up or [cancel] completes, so an abandoned one does not go on.
  Future<T> _send<T>(
    Future<T> Function(Future<void> abort) call, {
    required Duration timeout,
    Future<void>? cancel,
    required AppFailure Function(Object error) explain,
  }) async {
    final abort = Completer<void>();
    void stop() {
      if (!abort.isCompleted) abort.complete();
    }

    unawaited(cancel?.then((_) => stop()));
    try {
      return await call(abort.future).timeout(timeout);
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(explain(error), stackTrace);
    } finally {
      stop();
    }
  }
}
