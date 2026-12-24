import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/dates.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_draft.dart';
import 'scan_result.dart';

part 'proof_draft.freezed.dart';

/// Values the user should check because the AI was not sure.
enum ProofDoubt { total, date, reference }

/// What "Periksa bukti" shows, and its rules (Phase 5 spec §7.2 to §7.4). Fields
/// that do not belong to [type] may still hold what was chosen for the other
/// one; they are never sent.
@Freezed(toJson: false, fromJson: false)
abstract class ProofDraft with _$ProofDraft {
  const factory ProofDraft({
    /// A BCA transfer or a QRIS payment.
    required DocumentKind kind,

    /// An expense, or for BCA also a transfer between the user's own wallets.
    @Default(TransactionType.expense) TransactionType type,

    /// Without the [fee].
    int? total,

    /// The recipient or the shop.
    @Default('') String party,

    /// `BCA ••••1234`: only to recognise where the money went, never sent.
    String? account,
    required DateTime occurredAt,
    String? walletId,
    String? toWalletId,
    String? categoryId,

    /// Rupiah paid on top of [total]; 0 for none.
    @Default(0) int fee,
    String? feeCategoryId,
    @Default('') String reference,
    @Default('') String note,

    /// What to tell the user when the proof does not say it succeeded.
    String? statusWarning,

    /// The user knows that the money was sent all the same.
    @Default(false) bool statusConfirmed,
    @Default({}) Set<ProofDoubt> doubts,
    @Default(false) bool possibleDuplicate,
  }) = _ProofDraft;

  const ProofDraft._();

  /// The first state of the screen (spec §7.3). [feeCategoryId] is the category
  /// of the last fee; when it is no longer one of the active [categories], the
  /// user chooses again.
  factory ProofDraft.fromScan(
    ScanResult scan, {
    required DateTime now,
    required String? walletId,
    String? feeCategoryId,
    required List<Category> categories,
  }) {
    final warnings = scan.warnings;
    final total = scan.total ?? 0;
    final transfer = scan.transfer;
    final isBca = scan.kind == DocumentKind.bcaTransfer;
    return ProofDraft(
      kind: scan.kind,
      total: total > 0 ? total : null,
      party: shortText(scan.merchant ?? transfer.name ?? ''),
      account: transfer.account == null
          ? null
          : [?transfer.bank, transfer.account].join(' '),
      occurredAt: scan.occurredAt ?? truncateToMinute(now),
      walletId: walletId,
      // The amount of a QRIS payment is already all that was paid.
      fee: isBca ? math.max(0, scan.adminFee) : 0,
      feeCategoryId:
          categories.any(
            (category) =>
                category.id == feeCategoryId &&
                category.type == CategoryType.expense &&
                !category.archived,
          )
          ? feeCategoryId
          : null,
      reference: scan.reference ?? '',
      note: shortText(transfer.note ?? '', kMaxNoteLength),
      statusWarning: !warnings.contains('TRANSFER_NOT_SUCCESS')
          ? null
          : transfer.status == null
          ? 'Status tidak terbaca di bukti.'
          : 'Status di bukti: ${transfer.status}. '
                'Simpan hanya kalau uangnya sudah terkirim.',
      doubts: {
        if (warnings.contains('LOW_CONFIDENCE:total')) ProofDoubt.total,
        if (scan.occurredAt == null ||
            warnings.contains('LOW_CONFIDENCE:occurred_at') ||
            warnings.contains('DATE_SUSPICIOUS'))
          ProofDoubt.date,
        if (warnings.contains('LOW_CONFIDENCE:reference_no'))
          ProofDoubt.reference,
      },
      possibleDuplicate: warnings.contains('POSSIBLE_DUPLICATE'),
    );
  }

  bool get isBca => kind == DocumentKind.bcaTransfer;

  bool get isTransfer => type == TransactionType.transfer;

  /// The first reason "Simpan" is locked, for the user to read. Null when the
  /// proof can be saved.
  String? get problem {
    if ((total ?? 0) <= 0) return 'Isi nominal.';
    if (statusWarning != null && !statusConfirmed) {
      return 'Pastikan dulu uangnya sudah terkirim.';
    }
    if (walletId == null) return 'Pilih dompet.';
    if (isTransfer) {
      if (toWalletId == null) return 'Pilih dompet tujuan.';
    } else if (categoryId == null) {
      return 'Pilih kategori.';
    }
    return fee > 0 && feeCategoryId == null
        ? 'Pilih kategori biaya admin.'
        : null;
  }

  /// Pays from this wallet, which then cannot be the destination as well.
  ProofDraft withWallet(String id) =>
      copyWith(walletId: id, toWalletId: toWalletId == id ? null : toWalletId);

  /// The user has looked at a doubtful value.
  ProofDraft checked(ProofDoubt doubt) =>
      copyWith(doubts: {...doubts}..remove(doubt));

  /// The expense or transfer to record, without the fee.
  TransactionDraft toTransaction() => TransactionDraft(
    type: type,
    walletId: walletId,
    toWalletId: isTransfer ? toWalletId : null,
    occurredAt: occurredAt,
    transferAmount: isTransfer ? total : null,
    lines: [if (!isTransfer) LineDraft(categoryId: categoryId, amount: total)],
    merchant: isTransfer ? '' : party,
    note: note,
  );

  /// The expense the database adds for the fee; null without one.
  TransactionDraft? toFeeTransaction() => fee == 0
      ? null
      : TransactionDraft(
          type: TransactionType.expense,
          walletId: walletId,
          occurredAt: occurredAt,
          lines: [LineDraft(categoryId: feeCategoryId, amount: fee)],
          merchant: 'Biaya admin transfer',
        );

  /// Arguments of the `save_proof_transaction` RPC. Safe to send again with the
  /// same [id].
  Map<String, Object?> toSaveParams(String id, String extractionId) {
    final transaction = toTransaction().toUpdateParams(id);
    return {
      for (final name in const [
        'p_id',
        'p_wallet_id',
        'p_to_wallet_id',
        'p_occurred_at',
        'p_merchant_or_party',
        'p_note',
      ])
        name: transaction[name],
      'p_extraction_id': extractionId,
      'p_type': type.name,
      'p_category_id': isTransfer ? null : categoryId,
      'p_amount': total,
      'p_reference_no': _referenceOrNull,
      'p_fee_amount': fee,
      'p_fee_category_id': fee == 0 ? null : feeCategoryId,
      'p_final': {
        'doc_type': kind.code,
        'type': type.name,
        'merchant_or_party': party.trim().isEmpty ? null : party.trim(),
        'occurred_at': jakartaMinute(occurredAt),
        'total': total,
        'admin_fee': fee,
        'reference_no': _referenceOrNull,
      },
    };
  }

  String? get _referenceOrNull =>
      reference.trim().isEmpty ? null : reference.trim();
}
