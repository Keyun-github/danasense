import 'dart:async';
import 'dart:convert';

import 'package:danasense/core/dates.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/features/budgets/data/supabase_budget_repository.dart';
import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:danasense/features/categories/data/supabase_category_repository.dart';
import 'package:danasense/features/reports/data/supabase_report_repository.dart';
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
  late FutureOr<http.Response> Function() respond;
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
        final response = await respond();
        return http.Response(
          response.body,
          response.statusCode,
          headers: {'content-type': 'application/json', ...response.headers},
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

  group('transactions: every one of them', () {
    const changed = 'Data berubah saat dibaca. Coba ekspor lagi.';

    Map<String, Object?> row(
      String id, {
      String occurredAt = '2026-12-19T05:00:00+00:00',
      String type = 'expense',
      int total = 63000,
      List<int> lines = const [43000, 20000],
      String? referenceNo,
    }) => {
      'id': id,
      'type': type,
      'wallet_id': 'w1',
      'to_wallet_id': type == 'transfer' ? 'w2' : null,
      'occurred_at': occurredAt,
      'total_amount': total,
      'merchant_or_party': null,
      'note': null,
      'source': 'manual',
      'related_transaction_id': null,
      'reference_no': referenceNo,
      'transaction_lines': [
        for (final (index, amount) in lines.indexed)
          {
            'id': '$id-$index',
            'category_id': 'c1',
            'description': null,
            'amount': amount,
            'sort_order': index,
          },
      ],
    };

    /// Answers with [pages] in order. The first one says that there are [total].
    void answer(int total, List<List<Map<String, Object?>>> pages) {
      final left = [...pages];
      respond = () => http.Response(
        jsonEncode(left.removeAt(0)),
        200,
        headers: {'content-range': '0-1/$total'},
      );
    }

    Future<List<Transaction>> listAll() =>
        SupabaseTransactionRepository(client, pageSize: 2).listAll();

    Matcher failsWith(String message) =>
        throwsA(isA<AppFailure>().having((f) => f.message, 'message', message));

    test('the next page starts after the last ID', () async {
      answer(3, [
        [row('a'), row('b')],
        [row('c')],
      ]);
      expect((await listAll()).map((t) => t.id), ['a', 'b', 'c']);
      expect(requests.map((r) => r.url.path).toSet(), {
        '/rest/v1/transactions',
      });
      final queries = [for (final r in requests) r.url.queryParameters];
      expect(queries.map((q) => q['id']), [null, 'gt.b']);
      expect(queries.map((q) => q['limit']), ['2', '2']);
      for (final query in queries) {
        expect(query['order'], startsWith('id.asc'));
        expect(query['transaction_lines.order'], startsWith('sort_order.asc'));
      }
      final counted = [
        for (final r in requests)
          (r.headers['Prefer'] ?? '').contains('count=exact'),
      ];
      expect(counted, [true, false]);
    });

    test('oldest first', () async {
      answer(4, [
        [
          row('a', occurredAt: '2026-12-20T05:00:00+00:00'),
          row('b', occurredAt: '2026-11-01T05:00:00+00:00'),
        ],
        [
          row('c', occurredAt: '2026-12-19T05:00:00+00:00'),
          row('d', occurredAt: '2026-11-01T05:00:00+00:00'),
        ],
      ]);
      expect((await listAll()).map((t) => t.id), ['b', 'd', 'c', 'a']);
    });

    test('the reference number is read', () async {
      answer(1, [
        [row('a', referenceNo: '123')],
      ]);
      expect((await listAll()).single.referenceNo, '123');
      expect(
        requests.single.url.queryParameters['select']!.split(','),
        contains('reference_no'),
      );
    });

    test('no transactions', () async {
      respond = () =>
          http.Response('[]', 200, headers: {'content-range': '*/0'});
      expect(await listAll(), isEmpty);
      expect(requests, hasLength(1));
    });

    test('a server that sends smaller pages', () async {
      answer(3, [
        [row('a')],
        [row('b')],
        [row('c')],
      ]);
      expect(await listAll(), hasLength(3));
      expect(requests, hasLength(3));
    });

    test('a different count fails', () async {
      answer(3, [
        [row('a'), row('b')],
        [],
      ]);
      await expectLater(listAll(), failsWith(changed));

      // One was added on another phone.
      answer(3, [
        [row('a'), row('b')],
        [row('c'), row('d')],
      ]);
      await expectLater(listAll(), failsWith(changed));
    });

    test('missing lines fail', () async {
      answer(1, [
        [
          row('a', lines: [43000]),
        ],
      ]);
      await expectLater(listAll(), failsWith(changed));
    });

    test('a transfer has no lines', () async {
      answer(1, [
        [row('a', type: 'transfer', lines: [])],
      ]);
      expect((await listAll()).single.totalAmount, 63000);
    });

    test('a page that never comes', () async {
      respond = () => Completer<http.Response>().future;
      await expectLater(
        SupabaseTransactionRepository(
          client,
          pageTimeout: const Duration(milliseconds: 10),
        ).listAll(),
        failsWith('Tidak ada koneksi internet. Coba lagi.'),
      );
    });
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

  group('budgets', () {
    final november = DateTime(2026, 11);
    final december = DateTime(2026, 12);

    test('reads the asked months', () async {
      respond = () => http.Response(
        jsonEncode([
          {'category_id': 'c1', 'month': '2026-12-01', 'amount': 1500000},
        ]),
        200,
      );
      final budgets = await SupabaseBudgetRepository(client)
          .listFor([november, december]);
      expect(budgets, [
        Budget(categoryId: 'c1', month: december, amount: 1500000),
      ]);
      expect(sent(requests.single), 'GET /rest/v1/budgets');
      final query = requests.single.url.queryParameters;
      expect(query['select'], 'category_id,month,amount');
      expect(query['month']!.replaceAll('"', ''), 'in.(2026-11-01,2026-12-01)');
    });

    test('saving a budget is an upsert', () async {
      await SupabaseBudgetRepository(client)
          .save(Budget(categoryId: 'c1', month: december, amount: 1500000));
      final request = requests.single;
      expect(sent(request), 'POST /rest/v1/budgets');
      expect(
        request.url.queryParameters['on_conflict'],
        'user_id,category_id,month',
      );
      expect(
        request.headers['Prefer'],
        contains('resolution=merge-duplicates'),
      );
      expect(jsonDecode(request.body), {
        'category_id': 'c1',
        'month': '2026-12-01',
        'amount': 1500000,
      });
    });

    test('copying leaves the ones that exist alone', () async {
      await SupabaseBudgetRepository(client).addMissing([
        Budget(categoryId: 'c1', month: december, amount: 1500000),
        Budget(categoryId: 'c2', month: december, amount: 300000),
      ]);
      final request = requests.single;
      final query = request.url.queryParameters;
      expect(sent(request), 'POST /rest/v1/budgets');
      expect(query['on_conflict'], 'user_id,category_id,month');
      expect(
        request.headers['Prefer'],
        contains('resolution=ignore-duplicates'),
      );
      // The database fills in the user: no NULL may be sent for it.
      expect(query['columns'], isNot(contains('user_id')));
      expect(jsonDecode(request.body), [
        {'category_id': 'c1', 'month': '2026-12-01', 'amount': 1500000},
        {'category_id': 'c2', 'month': '2026-12-01', 'amount': 300000},
      ]);
    });

    test('an empty copy sends nothing', () async {
      await SupabaseBudgetRepository(client).addMissing([]);
      expect(requests, isEmpty);
    });

    test('deletes one category of one month', () async {
      await SupabaseBudgetRepository(client).delete('c1', december);
      expect(sent(requests.single), 'DELETE /rest/v1/budgets');
      final query = requests.single.url.queryParameters;
      expect(query['category_id'], 'eq.c1');
      expect(query['month'], 'eq.2026-12-01');
    });
  });

  test('reports: sends the bounds and names the months', () async {
    respond = () => http.Response(
      jsonEncode([
        {'period': 1, 'category_id': 'c1', 'amount': 1000},
        {'period': 3, 'category_id': 'c2', 'amount': 25000},
      ]),
      200,
    );
    final months = [for (var m = 10; m <= 12; m++) DateTime(2026, m)];
    expect(await SupabaseReportRepository(client).expensesByCategory(months), [
      (month: DateTime(2026, 10), categoryId: 'c1', amount: 1000),
      (month: DateTime(2026, 12), categoryId: 'c2', amount: 25000),
    ]);
    expect(sent(requests.single), 'POST /rest/v1/rpc/expense_by_category');
    expect(jsonDecode(requests.single.body), {
      'p_bounds': [
        for (final month in [...months, DateTime(2027)]) toDbTimestamp(month),
      ],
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
