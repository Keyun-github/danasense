import 'dart:convert';

import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/scan/domain/proof_draft.dart';
import 'package:danasense/features/scan/domain/scan_result.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/proofs.dart';
import '../../helpers/receipts.dart';

void main() {
  final proof = testProof();

  /// The BCA proof as an expense, with nothing missing.
  final complete = proof.copyWith(categoryId: 'kos');

  /// The same proof as a transfer to another wallet.
  final transfer = complete.copyWith(
    type: TransactionType.transfer,
    toWalletId: 'w2',
  );

  group('the first state', () {
    test('takes everything from a BCA proof', () {
      expect(proof.kind, DocumentKind.bcaTransfer);
      expect(proof.isBca, isTrue);
      expect(proof.type, TransactionType.expense);
      expect(proof.total, 250000);
      expect(proof.party, 'Budi Santoso');
      expect(proof.account, 'BCA ••••1234');
      expect(proof.occurredAt, DateTime.utc(2026, 12, 23, 5, 40));
      expect(proof.walletId, 'w1');
      expect((proof.fee, proof.feeCategoryId), (2500, 'bank'));
      expect(proof.reference, '2612 2312 4000 0042');
      expect(proof.note, 'Bayar kos');
      expect(proof.statusWarning, isNull);
      expect(proof.doubts, isEmpty);
      expect(proof.possibleDuplicate, isFalse);
      expect(proof.problem, 'Pilih kategori.');
    });

    test('a QRIS proof has no fee, account or note', () {
      final draft = testProof(scan: qrisProof(draft: {'admin_fee': 1000}));
      expect(draft.isBca, isFalse);
      expect((draft.total, draft.party), (35000, 'Kopi Pagi'));
      expect((draft.fee, draft.account, draft.note), (0, null, ''));
      expect(draft.reference, 'QR1');
    });

    test('the recipient comes from either name', () {
      final scan = bcaProof(draft: {'merchant_or_party': null});
      expect(testProof(scan: scan).party, 'Budi Santoso');
      final nameless = bcaProof(
        draft: {'merchant_or_party': null},
        transfer: {'to_name': null},
      );
      expect(testProof(scan: nameless).party, isEmpty);
    });

    test('the account is shown with its bank when that was read', () {
      String? account(Map<String, Object?> transfer) =>
          testProof(scan: bcaProof(transfer: transfer)).account;
      expect(account({'to_bank': null}), '••••1234');
      expect(account({'to_account': null}), isNull);
    });

    test('unusable amounts', () {
      ProofDraft read(Map<String, Object?> draft) =>
          testProof(scan: bcaProof(draft: draft));
      expect(read({'admin_fee': -2500}).fee, 0);
      expect(read({'total': null}).total, isNull);
      expect(read({'total': 0}).total, isNull);
      expect(read({'total': -5}).total, isNull);
    });

    test('no reference number', () {
      final scan = bcaProof(draft: {'reference_no': null});
      expect(testProof(scan: scan).reference, isEmpty);
    });

    test('no date: now without seconds, marked', () {
      final draft = testProof(scan: bcaProof(draft: {'occurred_at': null}));
      expect(draft.occurredAt, DateTime(2026, 12, 23, 14, 5));
      expect(draft.doubts, {ProofDoubt.date});
    });

    test('long texts are cut to what the fields hold', () {
      final draft = testProof(
        scan: bcaProof(
          draft: {'merchant_or_party': 'T' * 81},
          transfer: {'note': 'N' * 201},
        ),
      );
      expect((draft.party, draft.note), ('T' * 80, 'N' * 200));
    });

    test('what the AI was not sure of is marked', () {
      Set<ProofDoubt> doubts(String warning) =>
          testProof(scan: bcaProof(warnings: [warning])).doubts;
      expect(doubts('LOW_CONFIDENCE:total'), {ProofDoubt.total});
      expect(doubts('LOW_CONFIDENCE:occurred_at'), {ProofDoubt.date});
      expect(doubts('DATE_SUSPICIOUS'), {ProofDoubt.date});
      expect(doubts('LOW_CONFIDENCE:reference_no'), {ProofDoubt.reference});
      expect(doubts('LOW_CONFIDENCE:items'), isEmpty);
    });

    test('a possible duplicate', () {
      final scan = bcaProof(warnings: ['POSSIBLE_DUPLICATE']);
      expect(testProof(scan: scan).possibleDuplicate, isTrue);
    });

    test('a proof that does not say it succeeded', () {
      String? warning(String? status) => testProof(
        scan: bcaProof(
          warnings: ['TRANSFER_NOT_SUCCESS'],
          transfer: {'status': status},
        ),
      ).statusWarning;
      expect(
        warning('Sedang diproses'),
        'Status di bukti: Sedang diproses. '
        'Simpan hanya kalau uangnya sudah terkirim.',
      );
      expect(warning(null), 'Status tidak terbaca di bukti.');
    });

    test('an archived fee category is not used', () {
      String? used(List<Category> categories) =>
          testProof(categories: categories).feeCategoryId;
      expect(used([testCategory(id: 'bank')]), 'bank');
      expect(used([testCategory(id: 'bank', archived: true)]), isNull);
      expect(used([testCategory(id: 'kos')]), isNull, reason: 'deleted');
      expect(
        used([testCategory(id: 'bank', type: CategoryType.income)]),
        isNull,
      );
      expect(testProof(feeCategoryId: null).feeCategoryId, isNull);
    });
  });

  group('the first problem', () {
    test('in the order of the screen', () {
      // Each step repairs one thing, so everything after it is still missing.
      var draft = testProof(
        walletId: null,
        feeCategoryId: null,
        scan: bcaProof(
          draft: {'total': null},
          warnings: ['TRANSFER_NOT_SUCCESS'],
        ),
      );
      expect(draft.problem, 'Isi nominal.');
      expect(draft.copyWith(total: 0).problem, 'Isi nominal.');
      draft = draft.copyWith(total: 250000);
      expect(draft.problem, 'Pastikan dulu uangnya sudah terkirim.');
      draft = draft.copyWith(statusConfirmed: true);
      expect(draft.problem, 'Pilih dompet.');
      draft = draft.copyWith(walletId: 'w1');
      expect(draft.problem, 'Pilih kategori.');
      expect(
        draft.copyWith(type: TransactionType.transfer).problem,
        'Pilih dompet tujuan.',
      );
      draft = draft.copyWith(categoryId: 'kos');
      expect(draft.problem, 'Pilih kategori biaya admin.');
      expect(draft.copyWith(fee: 0).problem, isNull);
      expect(draft.copyWith(feeCategoryId: 'bank').problem, isNull);
    });

    test('a transfer needs no category', () {
      expect(transfer.copyWith(categoryId: null).problem, isNull);
    });
  });

  group('changing', () {
    test('switching the type keeps everything else', () {
      expect(
        complete
            .copyWith(type: TransactionType.transfer)
            .copyWith(type: TransactionType.expense),
        complete,
      );
    });

    test('the source cannot also be the destination', () {
      expect(transfer.withWallet('w2').toWalletId, isNull);
      expect(transfer.withWallet('w2').walletId, 'w2');
      expect(transfer.withWallet('w3').toWalletId, 'w2');
    });

    test('a value the user looked at is no longer marked', () {
      final draft = proof.copyWith(doubts: ProofDoubt.values.toSet());
      expect(draft.checked(ProofDoubt.date).doubts, {
        ProofDoubt.total,
        ProofDoubt.reference,
      });
    });
  });

  group('what is saved', () {
    test('an expense with a fee', () {
      expect(complete.toSaveParams('t1', 'e2'), {
        'p_id': 't1',
        'p_extraction_id': 'e2',
        'p_type': 'expense',
        'p_wallet_id': 'w1',
        'p_to_wallet_id': null,
        'p_category_id': 'kos',
        'p_occurred_at': '2026-12-23T05:40:00.000Z',
        'p_amount': 250000,
        'p_merchant_or_party': 'Budi Santoso',
        'p_note': 'Bayar kos',
        'p_reference_no': '2612 2312 4000 0042',
        'p_fee_amount': 2500,
        'p_fee_category_id': 'bank',
        'p_final': {
          'doc_type': 'bca_transfer',
          'type': 'expense',
          'merchant_or_party': 'Budi Santoso',
          'occurred_at': '2026-12-23T12:40',
          'total': 250000,
          'admin_fee': 2500,
          'reference_no': '2612 2312 4000 0042',
        },
      });
    });

    test('a transfer sends neither the category nor the recipient', () {
      final sent = transfer.toSaveParams('t1', 'e2');
      expect(sent['p_type'], 'transfer');
      expect(sent['p_to_wallet_id'], 'w2');
      expect(sent['p_amount'], 250000);
      expect(sent['p_category_id'], isNull);
      expect(sent['p_merchant_or_party'], isNull);
      expect(sent['p_fee_category_id'], 'bank');
    });

    test('an expense does not send a destination chosen earlier', () {
      final sent = transfer
          .copyWith(type: TransactionType.expense)
          .toSaveParams('t1', 'e2');
      expect(sent['p_to_wallet_id'], isNull);
    });

    test('without a fee its category is not sent', () {
      final sent = complete.copyWith(fee: 0).toSaveParams('t1', 'e2');
      expect((sent['p_fee_amount'], sent['p_fee_category_id']), (0, null));
    });

    test('empty texts are stored as null', () {
      final sent = complete
          .copyWith(party: ' ', note: ' ', reference: ' ')
          .toSaveParams('t1', 'e2');
      final last = sent['p_final']! as Map<String, Object?>;
      expect(
        [
          sent['p_merchant_or_party'],
          sent['p_note'],
          sent['p_reference_no'],
          last['merchant_or_party'],
          last['reference_no'],
        ],
        [null, null, null, null, null],
      );
    });

    test('the account is never sent', () {
      expect(complete.account, contains('1234'));
      expect(
        jsonEncode(complete.toSaveParams('t1', 'e2')),
        isNot(contains('1234')),
      );
    });

    test('the transactions it becomes', () {
      final expense = complete.toTransaction();
      expect(expense.problem, isNull);
      expect(expense.total, 250000);
      expect(expense.lines.single.categoryId, 'kos');
      final moved = transfer.toTransaction();
      expect(moved.problem, isNull);
      expect((moved.total, moved.toWalletId), (250000, 'w2'));

      final fee = complete.toFeeTransaction()!;
      expect(fee.type, TransactionType.expense);
      expect((fee.total, fee.merchant), (2500, 'Biaya admin transfer'));
      expect((fee.walletId, fee.occurredAt), ('w1', complete.occurredAt));
      expect(fee.lines.single.categoryId, 'bank');
      expect(complete.copyWith(fee: 0).toFeeTransaction(), isNull);
    });
  });

  group('the answer of the server', () {
    test('only an unknown document has a message', () {
      expect(warungSari().unsupportedMessage, isNull);
      expect(bcaProof().unsupportedMessage, isNull);
      expect(qrisProof().unsupportedMessage, isNull);
      expect(
        warungSari(draft: {'doc_type': 'unknown'}).unsupportedMessage,
        'Ini tidak terlihat seperti struk, bukti transfer BCA, atau bukti '
        'QRIS. Coba foto yang lebih jelas atau catat manual.',
      );
    });

    test('knows a proof that is already recorded', () {
      expect(bcaProof().alreadyRecorded, isFalse);
      expect(bcaProof(warnings: ['ALREADY_RECORDED']).alreadyRecorded, isTrue);
    });
  });
}
