import 'package:danasense/features/scan/domain/receipt_draft.dart';
import 'package:danasense/features/scan/domain/scan_result.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/receipts.dart';

void main() {
  final receipt = testReceipt();
  final [nasi, shampo] = receipt.items;

  /// Warung Sari with both categories chosen; only the total is left open.
  final categorized = receipt.withCategory({nasi.key}, 'c1').withCategory({
    shampo.key,
  }, 'c2');

  group('the first state', () {
    test('takes everything from the scan', () {
      expect(receipt.merchant, 'Warung Sari');
      expect(receipt.occurredAt, DateTime.utc(2026, 12, 23, 5, 40));
      expect(receipt.walletId, 'w1');
      expect(receipt.total, 92900);
      expect(receipt.tax, 10000);
      expect(nasi.name, 'Nasi ayam');
      expect(
        (nasi.quantity, nasi.unitPrice, nasi.amount),
        (2000, 25000, 50000),
      );
      expect((shampo.quantity, shampo.unitPrice), (1000, null));
      expect(nasi.key, isNot(shampo.key));
      expect(receipt.doubts, isEmpty);
      expect(receipt.possibleDuplicate, isFalse);
    });

    test('no date: now without seconds, marked', () {
      final draft = testReceipt(scan: warungSari(draft: {'occurred_at': null}));
      expect(draft.occurredAt, DateTime(2026, 12, 23, 14, 5));
      expect(draft.doubts, {Doubt.date});
    });

    test('a date without a time is midnight in WIB', () {
      final draft = testReceipt(
        scan: warungSari(draft: {'occurred_at': '2026-12-23T00:00:00+07:00'}),
      );
      expect(draft.occurredAt, DateTime.utc(2026, 12, 22, 17));
    });

    test('no total stays empty', () {
      final draft = testReceipt(scan: warungSari(draft: {'total': null}));
      expect(draft.total, isNull);
      expect(draft.status, ReceiptStatus.noTotal);
    });

    test('names are cut to 80 letters', () {
      final draft = testReceipt(
        scan: warungSari(
          draft: {
            'merchant_or_party': 'T' * 100,
            'items': [
              {'name': 'N' * 100, 'qty': 1, 'unit_price': null, 'amount': 5000},
            ],
          },
        ),
      );
      expect(draft.merchant, 'T' * 80);
      expect(draft.items.single.name, 'N' * 80);
    });

    test('a total without items: one item worth the total, extras at 0', () {
      final draft = testReceipt(
        scan: warungSari(
          draft: {
            'items': <Object?>[],
            'total': 50000,
            'tax': 5000,
            'discount': 1000,
            'service_charge': 500,
            'rounding': -50,
          },
        ),
      );
      expect(draft.items.single.name, 'Warung Sari');
      expect(draft.items.single.amount, 50000);
      expect(
        (draft.tax, draft.service, draft.discount, draft.rounding),
        (0, 0, 0, 0),
      );
      expect(draft.status, ReceiptStatus.matches);
    });

    test('neither items nor a shop: the item is called Belanja', () {
      final draft = testReceipt(
        scan: warungSari(
          draft: {'items': <Object?>[], 'merchant_or_party': null},
        ),
      );
      expect(draft.merchant, isEmpty);
      expect(draft.items.single.name, 'Belanja');
    });

    test('neither items nor a total: no items', () {
      final draft = testReceipt(
        scan: warungSari(draft: {'items': <Object?>[], 'total': null}),
      );
      expect(draft.items, isEmpty);
    });

    test('a tax or service below zero counts as a discount', () {
      final draft = testReceipt(
        scan: warungSari(
          draft: {'tax': -3000, 'service_charge': -2000, 'discount': 1000},
        ),
      );
      expect((draft.tax, draft.service, draft.discount), (0, 0, 6000));
    });

    test('an unusable quantity becomes 1', () {
      final draft = testReceipt(
        scan: warungSari(
          draft: {
            'items': [
              for (final qty in [0.0001, 1e12, 0.375])
                {'name': 'Gula', 'qty': qty, 'unit_price': null, 'amount': 1},
            ],
          },
        ),
      );
      expect(
        [for (final item in draft.items) item.quantity],
        [1000, 1000, 375],
      );
    });
  });

  group('marks', () {
    Set<Doubt> doubtsFor(String warning) =>
        testReceipt(scan: warungSari(warnings: [warning])).doubts;

    test('one per doubtful value', () {
      expect(doubtsFor('LOW_CONFIDENCE:total'), {Doubt.total});
      expect(doubtsFor('LOW_CONFIDENCE:occurred_at'), {Doubt.date});
      expect(doubtsFor('DATE_SUSPICIOUS'), {Doubt.date});
      expect(doubtsFor('LOW_CONFIDENCE:items'), {Doubt.items});
      expect(doubtsFor('LOW_CONFIDENCE:reference_no'), isEmpty);
      expect(doubtsFor('TOTAL_MISMATCH'), isEmpty);
    });

    test('ITEM_MISMATCH marks that item only', () {
      final draft = testReceipt(
        scan: warungSari(warnings: ['ITEM_MISMATCH:1']),
      );
      expect([for (final item in draft.items) item.doubtful], [false, true]);
      expect(draft.doubts, isEmpty);
    });

    test('POSSIBLE_DUPLICATE', () {
      final draft = testReceipt(
        scan: warungSari(warnings: ['POSSIBLE_DUPLICATE']),
      );
      expect(draft.possibleDuplicate, isTrue);
    });

    test('a checked value loses its own mark only', () {
      final draft = testReceipt(
        scan: warungSari(
          warnings: [
            'LOW_CONFIDENCE:total',
            'LOW_CONFIDENCE:items',
            'DATE_SUSPICIOUS',
            'ITEM_MISMATCH:0',
            'ITEM_MISMATCH:1',
          ],
        ),
      );
      expect(draft.checked(Doubt.total).doubts, {Doubt.date, Doubt.items});
      final after = draft.itemChecked(shampo.key);
      expect(after.doubts, {Doubt.total, Doubt.date});
      expect([for (final item in after.items) item.doubtful], [true, false]);
    });
  });

  test('quantity label', () {
    expect(nasi.quantityLabel, '2 × 25.000');
    expect(nasi.copyWith(amount: 49000).quantityLabel, '2 ×');
    expect(nasi.copyWith(unitPrice: null).quantityLabel, '2 ×');
    expect(
      nasi
          .copyWith(quantity: 375, unitPrice: 40000, amount: 15000)
          .quantityLabel,
      '0,375 × 40.000',
    );
    expect(shampo.quantityLabel, isNull);
    const big = 999999999999999;
    expect(
      nasi.copyWith(quantity: 999999000, unitPrice: big).quantityLabel,
      '999999 ×',
      reason: 'does not overflow',
    );
  });

  group('status', () {
    test('a difference of up to Rp100 matches', () {
      for (final (total, status) in [
        (null, ReceiptStatus.noTotal),
        (0, ReceiptStatus.noTotal),
        (92000, ReceiptStatus.matches),
        (92100, ReceiptStatus.matches),
        (91900, ReceiptStatus.matches),
        (92101, ReceiptStatus.differs),
        (91899, ReceiptStatus.differs),
      ]) {
        expect(receipt.copyWith(total: total).status, status, reason: '$total');
      }
    });

    test('every part of the receipt counts', () {
      final draft = receipt.copyWith(
        tax: 1,
        service: 20,
        rounding: -300,
        discount: 4000,
      );
      expect(draft.computed, 82000 + 1 + 20 - 300 - 4000);
      expect(draft.difference, 92900 - draft.computed);
    });

    test('accepting the total holds for this difference only', () {
      final accepted = receipt.acceptTotal();
      expect(accepted.status, ReceiptStatus.accepted);
      final changed = accepted.putItem(shampo.copyWith(amount: 32500));
      expect(changed.status, ReceiptStatus.differs);
      expect(changed.putItem(shampo).status, ReceiptStatus.accepted);
      expect(accepted.undoAccept().status, ReceiptStatus.differs);
    });
  });

  group('the reason Simpan is locked', () {
    test('one at a time, in this order', () {
      var draft = testReceipt(walletId: null).copyWith(total: null, items: []);
      expect(draft.problem, 'Isi total yang kamu bayar.');

      draft = draft.copyWith(total: 92900);
      expect(draft.problem, 'Barang + pajak Rp10.000, kurang Rp82.900');

      draft = draft.acceptTotal();
      expect(
        draft.problem,
        'Tambah minimal satu barang yang harganya lebih dari Rp0.',
      );

      draft = draft.copyWith(items: receipt.items).acceptTotal();
      expect(draft.problem, '2 barang belum punya kategori');
      draft = draft.withCategory({nasi.key}, 'c1');
      expect(draft.problem, '1 barang belum punya kategori');
      draft = draft.withCategory({shampo.key}, 'c1');
      expect(draft.problem, 'Pilih dompet.');
      expect(draft.copyWith(walletId: 'w1').problem, isNull);
    });

    test('too much, and items only', () {
      expect(
        receipt.copyWith(total: 90000).problem,
        'Barang + pajak Rp92.000, lebih Rp2.000',
      );
      expect(
        receipt.copyWith(tax: 0).problem,
        'Barang Rp82.000, kurang Rp10.900',
      );
    });

    test('an item without a price needs no category and is not saved', () {
      final draft = categorized
          .putItem(shampo.copyWith(amount: 0, categoryId: null))
          .acceptTotal();
      expect(draft.items.last.needsCategory, isFalse);
      expect(draft.problem, isNull);
      expect(draft.toTransaction().lines.single.amount, 92900);
    });

    test('a returned item lowers the sum, needs no category, is not saved', () {
      final draft = categorized
          .putItem(
            ReceiptItem(
              key: receipt.nextKey,
              name: 'Retur',
              quantity: 1000,
              amount: -10000,
            ),
          )
          .copyWith(total: 82000);
      expect(draft.items, hasLength(3));
      expect(draft.computed, 82000);
      expect(draft.problem, isNull);
      expect(draft.toTransaction().lines, hasLength(2));
      expect(draft.toTransaction().total, 82000);
    });
  });

  group('items', () {
    test('one category for all that need one', () {
      final draft = receipt
          .putItem(
            ReceiptItem(
              key: receipt.nextKey,
              name: 'Gratis',
              quantity: 1000,
              amount: 0,
            ),
          )
          .withCategory(const {}, 'c1');
      expect([for (final i in draft.items) i.categoryId], ['c1', 'c1', null]);
    });

    test('a category for chosen items only', () {
      final draft = receipt.withCategory({shampo.key}, 'c2');
      expect([for (final i in draft.items) i.categoryId], [null, 'c2']);
    });

    test('put, remove, and keys that are never used again', () {
      final key = receipt.nextKey;
      expect([nasi.key, shampo.key], isNot(contains(key)));
      final added = receipt.putItem(
        ReceiptItem(key: key, name: 'Es teh', quantity: 1000, amount: 5000),
      );
      expect(added.items.last.name, 'Es teh');
      expect(added.nextKey, isNot(key));
      final removed = added.removeItem(nasi.key);
      expect([for (final i in removed.items) i.name], ['Shampo', 'Es teh']);
      expect([shampo.key, key], isNot(contains(removed.nextKey)));
    });
  });

  group('saving', () {
    final complete = categorized.acceptTotal();

    test('the accepted difference is spread over the items', () {
      final transaction = complete.toTransaction();
      expect(transaction.type, TransactionType.expense);
      expect(transaction.total, 92900);
      expect(
        [for (final l in transaction.lines) (l.description, l.amount)],
        [('Nasi ayam', 56646), ('Shampo', 36254)],
      );
      expect(transaction.problem, isNull);
    });

    test('an item whose share is Rp0 is left out', () {
      final draft = complete
          .putItem(shampo.copyWith(amount: 1, categoryId: 'c2'))
          .copyWith(total: 1000, tax: 0, acceptedDifference: 1000 - 50001);
      expect(draft.problem, isNull);
      expect([for (final l in draft.toTransaction().lines) l.amount], [1000]);
    });

    test('what is sent and stored', () {
      expect(complete.toSaveParams('t1', 'e1'), {
        'p_id': 't1',
        'p_extraction_id': 'e1',
        'p_wallet_id': 'w1',
        'p_occurred_at': '2026-12-23T05:40:00.000Z',
        'p_lines': [
          {'category_id': 'c1', 'amount': 56646, 'description': 'Nasi ayam'},
          {'category_id': 'c2', 'amount': 36254, 'description': 'Shampo'},
        ],
        'p_merchant_or_party': 'Warung Sari',
        'p_note': null,
        'p_final': complete.toFinalJson(),
      });
      expect(complete.toFinalJson(), {
        'doc_type': 'receipt',
        'merchant_or_party': 'Warung Sari',
        'occurred_at': '2026-12-23T12:40',
        'total': 92900,
        'items': [
          {'name': 'Nasi ayam', 'amount': 50000},
          {'name': 'Shampo', 'amount': 32000},
        ],
        'tax': 10000,
        'service_charge': 0,
        'discount': 0,
        'rounding': 0,
        'accepted_difference': 900,
      });
    });

    test('an acceptance that no longer counts is not stored', () {
      final draft = complete.copyWith(total: 92000);
      expect(draft.status, ReceiptStatus.matches);
      expect(draft.toFinalJson()['accepted_difference'], 0);
    });

    test('empty texts are stored as null', () {
      final draft = complete.copyWith(merchant: '  ', note: ' ');
      final sent = draft.toSaveParams('t1', 'e1');
      expect(sent['p_merchant_or_party'], isNull);
      expect(sent['p_note'], isNull);
      expect(draft.toFinalJson()['merchant_or_party'], isNull);
    });
  });

  group('the answer of the server', () {
    test('only a receipt has no message', () {
      String? message(String type) =>
          warungSari(draft: {'doc_type': type}).unsupportedMessage;
      expect(message('receipt'), isNull);
      expect(
        message('unknown'),
        'Ini tidak terlihat seperti struk. '
        'Coba foto lebih dekat dan terang.',
      );
      const later =
          'Bukti transfer dan QRIS belum didukung. Catat manual dulu.';
      expect(message('bca_transfer'), later);
      expect(message('qris_payment'), later);
    });

    test('something else than a draft is an error', () {
      for (final json in <Map<String, Object?>>[
        {},
        {'code': 'AI_BUSY'},
        {'extraction_id': 'e1', 'draft': null, 'warnings': <Object?>[]},
      ]) {
        expect(() => ScanResult.fromJson(json), throwsA(anything));
      }
    });
  });
}
