import 'dart:typed_data';

import 'package:danasense/core/errors.dart';
import 'package:danasense/demo/demo_categories.dart';
import 'package:danasense/demo/demo_scans.dart';
import 'package:danasense/demo/demo_store.dart';
import 'package:danasense/demo/demo_transactions.dart';
import 'package:danasense/demo/prepared_scans.dart';
import 'package:danasense/features/scan/domain/proof_draft.dart';
import 'package:danasense/features/scan/domain/receipt_draft.dart';
import 'package:danasense/features/scan/domain/scan_result.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import 'fails.dart';

void main() {
  final now = DateTime(2026, 12, 26, 14, 5);
  final [receipt, bca, qris] = [
    for (final prepared in preparedScans(now)) prepared.scan,
  ];
  // The same bytes on purpose: only the object itself says which one it is.
  final photos = [
    for (var i = 0; i < 3; i++) Uint8List.fromList([1, 2, 3]),
  ];
  final [receiptPhoto, bcaPhoto, qrisPhoto] = photos;

  late DemoStore store;
  late DemoScanRepository scans;

  DemoScanRepository repository({Duration delay = Duration.zero}) =>
      DemoScanRepository(
        store,
        prepared: {receiptPhoto: receipt, bcaPhoto: bca, qrisPhoto: qris},
        delay: delay,
      );

  setUp(() {
    store = DemoStore(
      wallets: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2', name: 'GoPay'),
      ],
      categories: [
        testCategory(),
        testCategory(id: 'fee', name: 'Biaya bank'),
        testCategory(id: 'gone', archived: true),
      ],
    );
    scans = repository();
  });

  ReceiptDraft receiptDraft() => ReceiptDraft.fromScan(
    receipt,
    now: now,
    walletId: 'w1',
  ).withCategory({}, 'c1');

  ProofDraft proofDraft([ScanResult? scan]) => ProofDraft.fromScan(
    scan ?? bca,
    now: now,
    walletId: 'w1',
    categories: const [],
  ).copyWith(categoryId: 'c1', feeCategoryId: 'fee');

  Transaction feeOf(String id) => store.transactions.values.singleWhere(
    (transaction) => transaction.relatedTransactionId == id,
  );

  test('reading gives the result that belongs to the photo, with a new '
      'extraction id', () async {
    final first = await scans.read(bcaPhoto);
    expect(first.kind, DocumentKind.bcaTransfer);
    expect(first.transfer, bca.transfer);
    expect(
      (first.merchant, first.total, first.adminFee, first.reference),
      ('Budi Santoso', 275000, 2500, 'CONTOH0001'),
    );
    expect(first.occurredAt, bca.occurredAt);
    expect(first.warnings, isEmpty);

    final other = await scans.read(receiptPhoto);
    expect((other.items, other.tax), (receipt.items, 19624));
    expect((await scans.read(qrisPhoto)).kind, DocumentKind.qrisPayment);
    expect(
      (await scans.read(bcaPhoto)).extractionId,
      isNot(first.extractionId),
    );
  });

  test('cancelling ends the wait', () async {
    await repository(delay: const Duration(minutes: 1))
        .read(bcaPhoto, cancel: Future.value())
        .timeout(const Duration(seconds: 5));
  });

  test(
    'a receipt is saved with source receipt; its lines add up to the total',
    () async {
      await scans.save('t1', 'e1', receiptDraft());
      final saved = store.transactions['t1']!;
      expect((saved.source, saved.totalAmount), ('receipt', 198024));
      expect(saved.lines.map((line) => line.description), [
        for (final item in receipt.items) item.name,
      ]);
      expect(
        saved.lines.fold(0, (sum, line) => sum + line.amount),
        saved.totalAmount,
      );
    },
  );

  test('a receipt whose lines do not add up: DS301', () async {
    await expectLater(
      scans.save('t1', 'e1', receiptDraft().copyWith(items: [])),
      fails('DS301'),
    );
    expect(store.transactions, isEmpty);
  });

  test('a proof is saved with its source, reference and fee', () async {
    await scans.saveProof(
      't1',
      'e2',
      proofDraft().copyWith(reference: ' CONTOH 0001 '),
    );
    final saved = store.transactions['t1']!;
    expect(
      (saved.source, saved.referenceNo, saved.totalAmount),
      ('bca_transfer', 'CONTOH0001', 275000),
    );
    final fee = feeOf('t1');
    expect((fee.type, fee.totalAmount), (TransactionType.expense, 2500));
    expect(
      (fee.source, fee.merchantOrParty, fee.referenceNo),
      ('bca_transfer', 'Biaya admin transfer', null),
    );
    expect(fee.lines.single.categoryId, 'fee');
    expect(await scans.adminFeeCategory(), 'fee');

    await scans.saveProof('t2', 'e3', proofDraft(qris));
    expect(store.transactions['t2']!.source, 'qris');
    expect(store.transactions, hasLength(3));
  });

  test(
    'saving a proof again with the same id replaces it and its fee',
    () async {
      await scans.saveProof('t1', 'e2', proofDraft());
      final transfer = proofDraft().copyWith(
        type: TransactionType.transfer,
        toWalletId: 'w2',
      );
      await scans.saveProof('t1', 'e2', transfer);
      expect(store.transactions, hasLength(2));
      expect(store.transactions['t1']!.type, TransactionType.transfer);
      expect(feeOf('t1').totalAmount, 2500);

      await scans.saveProof('t1', 'e2', transfer.copyWith(fee: 0));
      expect(store.transactions.keys, ['t1']);
      // The last fee keeps its category.
      expect(await scans.adminFeeCategory(), 'fee');
    },
  );

  test(
    'a reference of another transaction: 23505, and nothing changes',
    () async {
      await scans.saveProof('t1', 'e2', proofDraft());
      final before = {...store.transactions};
      await expectLater(
        scans.saveProof(
          't2',
          'e3',
          proofDraft(qris).copyWith(reference: 'CONTOH 0001'),
        ),
        throwsA(
          isA<AppFailure>()
              .having((failure) => failure.code, 'code', '23505')
              .having(
                (failure) => failure.message,
                'message',
                contains('nomor referensi ini sudah tercatat'),
              ),
        ),
      );
      expect(store.transactions, before);
    },
  );

  test('a refused proof leaves the earlier one', () async {
    await scans.saveProof('t1', 'e2', proofDraft());
    final before = {...store.transactions};
    for (final refused in [
      proofDraft().copyWith(categoryId: 'gone'),
      proofDraft().copyWith(feeCategoryId: 'gone'),
    ]) {
      await expectLater(scans.saveProof('t1', 'e2', refused), fails('DS202'));
      expect(store.transactions, before);
      expect(await scans.adminFeeCategory(), 'fee');
    }
  });

  test(
    'opened again: a proof is recorded, a receipt is a possible duplicate',
    () async {
      await scans.save('t1', 'e1', receiptDraft());
      await scans.saveProof('t2', 'e2', proofDraft());
      await scans.saveProof('t3', 'e3', proofDraft(qris).copyWith(total: 1));
      expect((await scans.read(receiptPhoto)).warnings, {'POSSIBLE_DUPLICATE'});
      expect((await scans.read(bcaPhoto)).warnings, {'ALREADY_RECORDED'});
      expect((await scans.read(qrisPhoto)).warnings, {'POSSIBLE_DUPLICATE'});
    },
  );

  test(
    'the same amount is a possible duplicate up to 5 minutes away',
    () async {
      final at = qris.occurredAt!;
      for (final (minutes, type, expected) in [
        (5, TransactionType.expense, {'POSSIBLE_DUPLICATE'}),
        (-5, TransactionType.expense, {'POSSIBLE_DUPLICATE'}),
        (6, TransactionType.expense, <String>{}),
        (0, TransactionType.income, <String>{}),
      ]) {
        store.transactions['t1'] = testTransaction(
          type: type,
          occurredAt: at.add(Duration(minutes: minutes)),
          lines: [testLine(amount: 35000)],
        );
        expect((await scans.read(qrisPhoto)).warnings, expected);
      }
    },
  );

  test('a deleted proof can be saved again', () async {
    await scans.saveProof('t1', 'e2', proofDraft());
    await DemoTransactionRepository(store).delete('t1');
    expect((await scans.read(bcaPhoto)).warnings, isEmpty);
    await scans.saveProof('t2', 'e4', proofDraft());
    expect(store.transactions, hasLength(2));
  });

  test('the fee category is forgotten with its category', () async {
    final categories = DemoCategoryRepository(store);
    await scans.saveProof('t1', 'e2', proofDraft());
    await categories.setArchived('fee', true);
    expect(
      ProofDraft.fromScan(
        bca,
        now: now,
        walletId: 'w1',
        feeCategoryId: await scans.adminFeeCategory(),
        categories: await categories.list(),
      ).feeCategoryId,
      isNull,
    );
    await DemoTransactionRepository(store).delete('t1');
    await categories.delete('fee');
    expect(await scans.adminFeeCategory(), isNull);
  });
}
