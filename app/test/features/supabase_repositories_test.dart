import 'dart:convert';

import 'package:danasense/core/dates.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/features/categories/data/supabase_category_repository.dart';
import 'package:danasense/features/transactions/data/supabase_transaction_repository.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/domain/transaction_draft.dart';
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

  test('transactions: one request per month, lines included', () async {
    respond = () => http.Response(
      jsonEncode([
        {
          'id': 't1',
          'type': 'expense',
          'wallet_id': 'w1',
          'to_wallet_id': null,
          'occurred_at': '2026-12-19T05:00:00+00:00',
          'total_amount': 63000,
          'merchant_or_party': 'Indomaret',
          'note': null,
          'transaction_lines': [
            {
              'id': 'l1',
              'category_id': 'c1',
              'description': 'Kopi',
              'amount': 43000,
              'sort_order': 0,
            },
            {
              'id': 'l2',
              'category_id': 'c2',
              'description': null,
              'amount': 20000,
              'sort_order': 1,
            },
          ],
        },
      ]),
      200,
    );
    final from = DateTime(2026, 12);
    final to = DateTime(2027);
    final list = await SupabaseTransactionRepository(client)
        .listBetween(from, to);

    expect(
      list.single,
      testTransaction(
        occurredAt: DateTime.utc(2026, 12, 19, 5),
        merchantOrParty: 'Indomaret',
        lines: [
          testLine(description: 'Kopi', amount: 43000),
          testLine(id: 'l2', categoryId: 'c2', amount: 20000, sortOrder: 1),
        ],
      ),
    );
    expect(sent(requests.single), 'GET /rest/v1/transactions');
    final query = requests.single.url.queryParametersAll;
    expect(query['select']!.single, contains('transaction_lines('));
    expect(
      query['select']!.single.split(','),
      containsAll(['source', 'related_transaction_id']),
    );
    expect(query['occurred_at'], [
      'gte.${toDbTimestamp(from)}',
      'lt.${toDbTimestamp(to)}',
    ]);
    expect(
      query['order']!.single,
      matches(r'^occurred_at\.desc\S*,created_at\.desc'),
    );
    expect(
      query['transaction_lines.order']!.single,
      startsWith('sort_order.asc'),
    );
  });

  test('transactions: where one came from', () async {
    Map<String, Object?> row(String id, String source, String? related) => {
      'id': id,
      'type': 'transfer',
      'wallet_id': 'w1',
      'to_wallet_id': 'w2',
      'occurred_at': '2026-12-19T05:00:00+00:00',
      'total_amount': 25000,
      'merchant_or_party': null,
      'note': null,
      'source': source,
      'related_transaction_id': related,
      'transaction_lines': <Object?>[],
    };
    respond = () => http.Response(
      jsonEncode([
        row('t1', 'bca_transfer', null),
        row('t2', 'bca_transfer', 't1'),
        row('t3', 'qris', null),
      ]),
      200,
    );
    final list = await SupabaseTransactionRepository(client)
        .listBetween(DateTime(2026, 12), DateTime(2027));
    expect(list.map((t) => (t.source, t.relatedTransactionId)), [
      ('bca_transfer', null),
      ('bca_transfer', 't1'),
      ('qris', null),
    ]);
    expect(list.map((t) => t.mayHaveFee), [true, false, false]);
  });

  test('transactions: writes go through the RPCs', () async {
    final repository = SupabaseTransactionRepository(client);
    final draft = TransactionDraft(
      type: TransactionType.expense,
      walletId: 'w1',
      occurredAt: DateTime(2026, 12, 19, 14, 5),
      lines: const [LineDraft(categoryId: 'c1', amount: 25000)],
    );
    respond = () => http.Response('"t1"', 200);
    await repository.create('t1', draft);
    respond = () => http.Response('', 204);
    await repository.update('t1', draft);
    await repository.delete('t1');

    expect(requests.map(sent), [
      'POST /rest/v1/rpc/create_transaction_with_lines',
      'POST /rest/v1/rpc/update_transaction_with_lines',
      'DELETE /rest/v1/transactions id=eq.t1',
    ]);
    expect(jsonDecode(requests[0].body), draft.toCreateParams('t1'));
    expect(jsonDecode(requests[1].body), draft.toUpdateParams('t1'));
  });

  test('transactions: the expense total comes from the database', () async {
    respond = () => http.Response('63000', 200);
    final from = DateTime(2026, 12);
    final to = DateTime(2027);
    expect(
      await SupabaseTransactionRepository(client).expenseTotalBetween(from, to),
      63000,
    );
    expect(sent(requests.single), 'POST /rest/v1/rpc/expense_total_between');
    expect(jsonDecode(requests.single.body), {
      'p_from': toDbTimestamp(from),
      'p_to': toDbTimestamp(to),
    });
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
