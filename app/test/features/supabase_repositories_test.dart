import 'dart:convert';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/categories/data/supabase_category_repository.dart';
import 'package:danasense/features/wallets/data/supabase_wallet_repository.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fixtures.dart';

/// Checks the requests the repositories send, without a server.
void main() {
  late List<http.Request> requests;
  late http.Response Function() respond;
  late SupabaseClient client;

  setUp(() {
    requests = [];
    respond = () => http.Response('', 204);
    client = SupabaseClient(
      'http://supabase.test',
      'publishable-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        final response = respond();
        return http.Response(
          response.body,
          response.statusCode,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
  });

  String sent(http.Request r) =>
      '${r.method} ${r.url.path}'
      '${r.url.queryParameters.containsKey('id') ? ' id=${r.url.queryParameters['id']}' : ''}';

  test('wallets: reads the balances view', () async {
    respond = () => http.Response(
      jsonEncode([
        {
          'wallet_id': 'w1',
          'name': 'BCA',
          'kind': 'bank',
          'is_primary': true,
          'archived': false,
          'opening_balance': 0,
          'opening_balance_at': '2026-12-19T07:30:00+00:00',
          'balance': 5000,
        },
      ]),
      200,
    );
    final wallets = await SupabaseWalletRepository(client).list();
    expect(wallets.single.balance, 5000);
    expect(sent(requests.single), 'GET /rest/v1/v_wallet_balances');
  });

  test('wallets: writes go to the table, primary through the RPC', () async {
    final repository = SupabaseWalletRepository(client);
    final draft = WalletDraft(
      name: 'BCA',
      kind: WalletKind.bank,
      openingBalance: 100,
      openingBalanceAt: DateTime.utc(2026, 12, 19),
    );
    await repository.create(draft);
    await repository.update('w1', draft);
    await repository.setPrimary('w1');
    await repository.setArchived('w1', true);
    await repository.delete('w1');

    expect(requests.map(sent), [
      'POST /rest/v1/wallets',
      'PATCH /rest/v1/wallets id=eq.w1',
      'POST /rest/v1/rpc/set_primary_wallet',
      'PATCH /rest/v1/wallets id=eq.w1',
      'DELETE /rest/v1/wallets id=eq.w1',
    ]);
    expect(jsonDecode(requests[0].body), draft.toRow());
    expect(jsonDecode(requests[2].body), {'p_wallet_id': 'w1'});
    expect(jsonDecode(requests[3].body), {'archived': true});
  });

  test('categories: a batch is one request, parents first', () async {
    await SupabaseCategoryRepository(client).createMany([
      testCategoryDraft(id: 'p', name: 'Tagihan'),
      testCategoryDraft(id: 's', name: 'Listrik', parentId: 'p'),
    ]);

    expect(sent(requests.single), 'POST /rest/v1/categories');
    final rows = jsonDecode(requests.single.body) as List;
    expect(rows.map((r) => (r as Map)['id']), ['p', 's']);
    expect((rows.last as Map)['parent_id'], 'p');
    expect(requests.single.headers['Prefer'], contains('missing=default'));
  });

  test('categories: reorder updates each entry', () async {
    await SupabaseCategoryRepository(client).reorder({'c1': 1, 'c2': 0});
    expect(requests.map(sent), [
      'PATCH /rest/v1/categories id=eq.c1',
      'PATCH /rest/v1/categories id=eq.c2',
    ]);
  });

  test('a database error becomes an AppFailure with its code', () async {
    respond = () => http.Response(
      jsonEncode({'code': 'DS102', 'message': 'primary wallet'}),
      400,
    );
    await expectLater(
      SupabaseWalletRepository(client).setArchived('w1', true),
      throwsA(
        isA<AppFailure>()
            .having((f) => f.code, 'code', 'DS102')
            .having((f) => f.message, 'message', startsWith('Dompet utama')),
      ),
    );
  });
}
