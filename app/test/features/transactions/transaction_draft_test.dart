import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/domain/transaction_draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime(2026, 12, 19, 14, 5);
  final expense = TransactionDraft(
    type: TransactionType.expense,
    walletId: 'w1',
    occurredAt: at,
    lines: const [
      LineDraft(categoryId: 'c1', amount: 43000, description: ' Kopi '),
      LineDraft(categoryId: 'c2', amount: 20000),
    ],
  );
  final transfer = TransactionDraft(
    type: TransactionType.transfer,
    walletId: 'w1',
    toWalletId: 'w2',
    occurredAt: at,
    transferAmount: 50000,
  );

  group('problem', () {
    test('a complete draft has none', () {
      expect(expense.problem, isNull);
      expect(expense.copyWith(type: TransactionType.income).problem, isNull);
      expect(transfer.problem, isNull);
    });

    test('expense and income', () {
      expect(expense.copyWith(walletId: null).problem, 'Pilih dompet.');
      const category = 'Pilih kategori untuk setiap baris.';
      expect(expense.copyWith(lines: const []).problem, category);
      expect(
        expense
            .copyWith(lines: [expense.lines.first, const LineDraft(amount: 1)])
            .problem,
        category,
      );
      const amount = 'Isi jumlah setiap baris, lebih dari Rp0.';
      for (final value in [null, 0]) {
        expect(
          expense
              .copyWith(
                lines: [
                  expense.lines.first,
                  LineDraft(categoryId: 'c2', amount: value),
                ],
              )
              .problem,
          amount,
        );
      }
    });

    test('transfer', () {
      expect(transfer.copyWith(walletId: null).problem, 'Pilih dompet asal.');
      expect(
        transfer.copyWith(toWalletId: null).problem,
        'Pilih dompet tujuan.',
      );
      expect(
        transfer.copyWith(toWalletId: 'w1').problem,
        'Dompet tujuan harus berbeda dari dompet asal.',
      );
      for (final value in [null, 0]) {
        expect(
          transfer.copyWith(transferAmount: value).problem,
          'Isi jumlah, lebih dari Rp0.',
        );
      }
    });
  });

  test('total follows the lines, or the transfer amount', () {
    expect(expense.total, 63000);
    expect(
      expense.copyWith(lines: [...expense.lines, const LineDraft()]).total,
      63000,
    );
    expect(expense.copyWith(lines: const []).total, 0);
    expect(transfer.total, 50000);
    expect(transfer.copyWith(transferAmount: null).total, 0);
  });

  test('an expense leaves out what was typed on the transfer tab', () {
    final params = expense
        .copyWith(toWalletId: 'w2', transferAmount: 5, merchant: ' Indomaret ')
        .toCreateParams('t1');
    expect(params, {
      'p_id': 't1',
      'p_type': 'expense',
      'p_wallet_id': 'w1',
      'p_occurred_at': at.toUtc().toIso8601String(),
      'p_lines': [
        {'category_id': 'c1', 'amount': 43000, 'description': 'Kopi'},
        {'category_id': 'c2', 'amount': 20000, 'description': null},
      ],
      'p_to_wallet_id': null,
      'p_amount': null,
      'p_merchant_or_party': 'Indomaret',
      'p_note': null,
    });
    expect(params['p_occurred_at'], endsWith('Z'));
  });

  test('a transfer leaves out what was typed on the other tabs', () {
    expect(
      transfer
          .copyWith(lines: expense.lines, merchant: 'Indomaret', note: 'Top up')
          .toCreateParams('t1'),
      {
        'p_id': 't1',
        'p_type': 'transfer',
        'p_wallet_id': 'w1',
        'p_occurred_at': at.toUtc().toIso8601String(),
        'p_lines': <Object>[],
        'p_to_wallet_id': 'w2',
        'p_amount': 50000,
        'p_merchant_or_party': null,
        'p_note': 'Top up',
      },
    );
  });

  test('an update sends the same without the type', () {
    expect(
      transfer.toUpdateParams('t1'),
      transfer.toCreateParams('t1')..remove('p_type'),
    );
  });
}
