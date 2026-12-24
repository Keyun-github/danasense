import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/scan/data/supabase_scan_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/proofs.dart';
import '../../helpers/receipts.dart';

/// Checks the requests and how every answer ends up in front of the user,
/// without a server.
void main() {
  late List<http.Request> requests;
  late Future<http.Response> Function() respond;
  late SupabaseScanRepository repository;

  const json = {'content-type': 'application/json'};
  final photo = Uint8List.fromList([255, 216, 255, 1]);

  void answer(int status, Object? body) =>
      respond = () async =>
          http.Response(jsonEncode(body), status, headers: json);

  SupabaseScanRepository build({
    Duration readTimeout = SupabaseScanRepository.defaultReadTimeout,
    Duration saveTimeout = SupabaseScanRepository.defaultSaveTimeout,
    Duration feeCategoryTimeout =
        SupabaseScanRepository.defaultFeeCategoryTimeout,
  }) {
    final client = SupabaseClient(
      'http://supabase.test',
      'publishable-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        final response = await respond();
        return http.Response.bytes(
          response.bodyBytes,
          response.statusCode,
          headers: response.headers,
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    return SupabaseScanRepository(
      client,
      readTimeout: readTimeout,
      saveTimeout: saveTimeout,
      feeCategoryTimeout: feeCategoryTimeout,
    );
  }

  setUp(() {
    requests = [];
    answer(200, warungSariJson());
    repository = build();
  });

  Matcher failsWith(String message) => throwsA(
    isA<AppFailure>().having((failure) => failure.message, 'message', message),
  );

  Future<void> save() => repository.save(
    't1',
    'e1',
    testReceipt().withCategory(const {}, 'c1').acceptTotal(),
  );

  test('read sends the photo and returns what was read', () async {
    final result = await repository.read(photo);
    expect(result.extractionId, 'e1');
    expect(result.items.first.name, 'Nasi ayam');
    expect(result.warnings, {'TOTAL_MISMATCH'});

    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/functions/v1/extract-document');
    expect(jsonDecode(request.body), {
      'image_base64': base64Encode(photo),
      'mime_type': 'image/jpeg',
      'doc_type_hint': 'auto',
    });
  });

  test('save sends the eight arguments of the RPC', () async {
    answer(200, 't1');
    await save();
    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/rest/v1/rpc/save_receipt_transaction');
    expect(
      (jsonDecode(request.body) as Map).keys,
      unorderedEquals([
        'p_id',
        'p_extraction_id',
        'p_wallet_id',
        'p_occurred_at',
        'p_lines',
        'p_merchant_or_party',
        'p_note',
        'p_final',
      ]),
    );
  });

  Future<void> saveProof() =>
      repository.saveProof('t1', 'e2', testProof().copyWith(categoryId: 'kos'));

  test('saveProof sends the arguments of the RPC', () async {
    answer(200, 't1');
    await saveProof();
    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/rest/v1/rpc/save_proof_transaction');
    expect(
      jsonDecode(request.body),
      testProof().copyWith(categoryId: 'kos').toSaveParams('t1', 'e2'),
    );
  });

  group('the category of the last fee', () {
    test('comes from the settings of the user', () async {
      answer(200, [
        {'admin_fee_category_id': 'bank'},
      ]);
      expect(await repository.adminFeeCategory(), 'bank');
      final request = requests.single;
      expect(request.method, 'GET');
      expect(request.url.path, '/rest/v1/user_settings');
      expect(request.url.queryParameters['select'], 'admin_fee_category_id');
    });

    test('is null before the first fee, or after it was deleted', () async {
      answer(200, <Object?>[]);
      expect(await repository.adminFeeCategory(), isNull);
      answer(200, [
        {'admin_fee_category_id': null},
      ]);
      expect(await repository.adminFeeCategory(), isNull);
    });

    test('does not keep the user waiting', () async {
      expect(
        SupabaseScanRepository.defaultFeeCategoryTimeout,
        const Duration(seconds: 5),
      );
      repository = build(feeCategoryTimeout: const Duration(milliseconds: 50));
      respond = () => Completer<http.Response>().future;
      await expectLater(
        repository.adminFeeCategory(),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  const expired = 'Sesi berakhir. Keluar lalu masuk lagi.';
  const unknown = 'Terjadi kesalahan. Coba lagi.';
  const offline = 'Tidak ada koneksi internet. Coba lagi.';

  group('read: every answer of the server has its text (spec §8.3)', () {
    for (final (status, code, message) in [
      (401, 'UNAUTHORIZED', expired),
      (403, 'NO_WALLET', 'Buat dompet dulu.'),
      (403, 'NO_CATEGORY', 'Buat kategori pengeluaran dulu.'),
      (400, 'BAD_REQUEST', 'Foto tidak bisa dibaca. Coba foto lain.'),
      (413, 'IMAGE_TOO_LARGE', 'Foto terlalu besar. Coba foto ulang.'),
      (
        429,
        'DAILY_LIMIT',
        'Batas 30 scan hari ini sudah habis. Coba besok atau catat manual.',
      ),
      (503, 'AI_BUSY', 'Pembaca foto sedang sibuk. Coba lagi sebentar.'),
      (
        503,
        'AI_QUOTA',
        'Kuota pembaca foto hari ini habis. Coba besok atau catat manual.',
      ),
      (502, 'AI_FAILED', 'Foto belum bisa dibaca. Coba lagi atau foto ulang.'),
      (500, 'INTERNAL', unknown),
      // The gateway in front of the function, with a text or a number.
      (401, 'UNAUTHORIZED_ASYMMETRIC_JWT', expired),
      (401, 401, expired),
      (546, 'WORKER_LIMIT', unknown),
    ]) {
      test('$status $code', () async {
        answer(status, {'code': code, 'message': 'Invalid JWT'});
        await expectLater(repository.read(photo), failsWith(message));
      });
    }

    test('500 with an HTML page', () async {
      respond = () async => http.Response(
        '<html>Bad gateway</html>',
        500,
        headers: {'content-type': 'text/html'},
      );
      await expectLater(repository.read(photo), failsWith(unknown));
    });

    test('200 with something else than a draft', () async {
      for (final body in <Object?>[
        'ok',
        <Object?>[],
        {'draft': null},
      ]) {
        answer(200, body);
        await expectLater(repository.read(photo), failsWith(unknown));
      }
    });
  });

  test('read without internet', () async {
    for (final error in <Object>[
      http.ClientException('Connection closed'),
      const SocketException('Failed host lookup'),
      AuthRetryableFetchException(message: 'Failed host lookup'),
    ]) {
      respond = () async => throw error;
      await expectLater(repository.read(photo), failsWith(offline));
    }
  });

  test('read with a login that can no longer be refreshed', () async {
    respond = () async => throw const AuthException('Refresh token not found');
    await expectLater(repository.read(photo), failsWith(expired));
  });

  test('a reader that does not answer', () async {
    expect(
      SupabaseScanRepository.defaultReadTimeout,
      const Duration(seconds: 60),
    );
    repository = build(readTimeout: const Duration(milliseconds: 50));
    respond = () => Completer<http.Response>().future;
    await expectLater(
      repository.read(photo),
      failsWith('Pembaca foto terlalu lama menjawab. Coba lagi.'),
    );
  });

  test('cancelling, or giving up, stops the request', () async {
    // A real server and client: only those know about aborting.
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final started = StreamController<void>();
    final gone = StreamController<void>();
    server.listen((request) async {
      await request.drain<void>();
      final socket = await request.response.detachSocket(writeHeaders: false);
      socket.listen((_) {}, onDone: () => gone.add(null), onError: (_) {});
      started.add(null);
    });
    final starts = StreamIterator(started.stream);
    final ends = StreamIterator(gone.stream);

    Future<void> read(Duration timeout, {Future<void>? cancel}) async {
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'publishable-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: http.Client(),
      );
      addTearDown(client.dispose);
      await SupabaseScanRepository(
        client,
        readTimeout: timeout,
      ).read(photo, cancel: cancel);
    }

    final cancel = Completer<void>();
    final cancelled = expectLater(
      read(const Duration(seconds: 20), cancel: cancel.future),
      throwsA(isA<AppFailure>()),
    );
    await starts.moveNext();
    cancel.complete();
    await cancelled;
    await ends.moveNext();

    await expectLater(
      read(const Duration(milliseconds: 300)),
      failsWith('Pembaca foto terlalu lama menjawab. Coba lagi.'),
    );
    await ends.moveNext();
  }, timeout: const Timeout(Duration(seconds: 15)));

  group('save', () {
    test('without an answer for 30 seconds: no connection', () async {
      expect(
        SupabaseScanRepository.defaultSaveTimeout,
        const Duration(seconds: 30),
      );
      repository = build(saveTimeout: const Duration(milliseconds: 50));
      respond = () => Completer<http.Response>().future;
      await expectLater(save(), failsWith(offline));
    });

    test('refused by the database', () async {
      for (final (code, message) in [
        (
          'DS202',
          'Kategori ini sudah diarsipkan. '
              'Pilih kategori lain atau pulihkan dulu.',
        ),
        ('23505', 'Struk ini sudah dicatat. Cek di Riwayat.'),
        ('DS301', 'Total transaksi harus sama dengan jumlah semua baris.'),
      ]) {
        answer(400, {'code': code, 'message': 'no', 'details': null});
        await expectLater(save(), failsWith(message));
      }
    });

    test('a proof or reference number that is recorded already', () async {
      answer(409, {'code': '23505', 'message': 'no', 'details': null});
      await expectLater(
        saveProof(),
        failsWith(
          'Bukti atau nomor referensi ini sudah tercatat. Cek di Riwayat. '
          'Kalau ini pembayaran lain, kosongkan No. referensi.',
        ),
      );
    });
  });
}
