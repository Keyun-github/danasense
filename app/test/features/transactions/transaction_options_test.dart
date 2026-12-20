import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/domain/transaction_draft.dart';
import 'package:danasense/features/transactions/domain/transaction_options.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  group('walletOptions', () {
    final all = [
      testWallet(id: 'go', name: 'GoPay'),
      testWallet(id: 'old', name: 'Lama', archived: true),
      testWallet(id: 'old2', name: 'Lama 2', archived: true),
      testWallet(id: 'bca', name: 'BCA'),
      testWallet(id: 'cash', name: 'Tunai', isPrimary: true),
    ];
    List<String> ids({String? keepId, String? exceptId}) => [
      for (final w in walletOptions(all, keepId: keepId, exceptId: exceptId))
        w.id,
    ];

    test('active wallets, the primary one first', () {
      expect(ids(), ['cash', 'bca', 'go']);
    });

    test('an archived wallet stays only when it is kept', () {
      expect(ids(keepId: 'old'), ['cash', 'bca', 'go', 'old']);
    });

    test('leaves one out', () {
      expect(ids(exceptId: 'cash'), ['bca', 'go']);
      expect(ids(keepId: 'old', exceptId: 'old'), ['cash', 'bca', 'go']);
    });
  });

  test('categoryOptions: the tree of one type, plus what is kept', () {
    final all = [
      testCategory(id: 'kopi', parentId: 'makan', name: 'Kopi'),
      testCategory(id: 'makan', name: 'Makan'),
      testCategory(id: 'gaji', name: 'Gaji', type: CategoryType.income),
      testCategory(id: 'rokok', parentId: 'makan', name: 'R', archived: true),
      testCategory(id: 'x', name: 'X', archived: true),
    ];
    List<(String, int)> options(CategoryType type, [Set<String>? keep]) => [
      for (final row in categoryOptions(all, type, keepIds: keep ?? const {}))
        (row.category.id, row.depth),
    ];

    expect(options(CategoryType.expense), [('makan', 0), ('kopi', 1)]);
    expect(options(CategoryType.expense, {'rokok', 'gaji'}), [
      ('makan', 0),
      ('kopi', 1),
      ('rokok', 0),
    ]);
    expect(options(CategoryType.income), [('gaji', 0)]);
  });

  test('walletsNotAffected: each wallet counts from its own opening', () {
    final noon = DateTime(2026, 12, 19, 12);
    final wallets = [
      testWallet(id: 'bca', openingBalanceAt: noon),
      testWallet(
        id: 'go',
        openingBalanceAt: noon.add(const Duration(hours: 1)),
      ),
    ];
    List<String> names(DateTime at, {bool transfer = false}) => [
      for (final w in walletsNotAffected(
        TransactionDraft(
          type: transfer ? TransactionType.transfer : TransactionType.expense,
          walletId: 'bca',
          // Left over from the transfer tab when this is an expense.
          toWalletId: 'go',
          occurredAt: at,
        ),
        wallets,
      ))
        w.id,
    ];

    final justBefore = noon.subtract(const Duration(minutes: 1));
    expect(names(justBefore), ['bca']);
    expect(names(noon), isEmpty);
    expect(names(justBefore, transfer: true), ['bca', 'go']);
    expect(names(noon, transfer: true), ['go']);
  });
}
