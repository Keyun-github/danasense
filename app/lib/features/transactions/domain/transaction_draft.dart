import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/dates.dart';
import 'transaction.dart';

part 'transaction_draft.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class LineDraft with _$LineDraft {
  const factory LineDraft({
    String? categoryId,
    int? amount,
    @Default('') String description,
  }) = _LineDraft;
}

/// What the user fills in. It may be incomplete: see [problem]. Fields that do
/// not belong to [type] may still hold what was typed on another tab; they are
/// never sent.
@Freezed(toJson: false, fromJson: false)
abstract class TransactionDraft with _$TransactionDraft {
  const factory TransactionDraft({
    required TransactionType type,
    String? walletId,
    String? toWalletId,
    required DateTime occurredAt,
    int? transferAmount,
    @Default([]) List<LineDraft> lines,
    @Default('') String merchant,
    @Default('') String note,
  }) = _TransactionDraft;

  const TransactionDraft._();

  bool get _isTransfer => type == TransactionType.transfer;

  int get total => _isTransfer
      ? transferAmount ?? 0
      : lines.fold(0, (sum, line) => sum + (line.amount ?? 0));

  /// The first thing that is still missing or wrong, for the user to read. Null
  /// when the draft can be saved.
  String? get problem {
    bool missing(int? amount) => amount == null || amount <= 0;

    if (_isTransfer) {
      if (walletId == null) return 'Pilih dompet asal.';
      if (toWalletId == null) return 'Pilih dompet tujuan.';
      if (toWalletId == walletId) {
        return 'Dompet tujuan harus berbeda dari dompet asal.';
      }
      return missing(transferAmount) ? 'Isi jumlah, lebih dari Rp0.' : null;
    }
    if (walletId == null) return 'Pilih dompet.';
    if (lines.isEmpty || lines.any((line) => line.categoryId == null)) {
      return 'Pilih kategori untuk setiap baris.';
    }
    return lines.any((line) => missing(line.amount))
        ? 'Isi jumlah setiap baris, lebih dari Rp0.'
        : null;
  }

  /// Arguments of the `create_transaction_with_lines` RPC. Sending the same
  /// [id] again updates the transaction instead of adding a second one.
  Map<String, Object?> toCreateParams(String id) => {
    'p_type': type.name,
    ...toUpdateParams(id),
  };

  /// Arguments of the `update_transaction_with_lines` RPC. The type of a saved
  /// transaction never changes.
  Map<String, Object?> toUpdateParams(String id) => {
    'p_id': id,
    'p_wallet_id': walletId,
    'p_occurred_at': toDbTimestamp(occurredAt),
    'p_lines': [
      if (!_isTransfer)
        for (final line in lines)
          {
            'category_id': line.categoryId,
            'amount': line.amount,
            'description': _textOrNull(line.description),
          },
    ],
    'p_to_wallet_id': _isTransfer ? toWalletId : null,
    'p_amount': _isTransfer ? transferAmount : null,
    'p_merchant_or_party': _isTransfer ? null : _textOrNull(merchant),
    'p_note': _textOrNull(note),
  };
}

String? _textOrNull(String text) {
  final trimmed = text.trim();
  return trimmed.isEmpty ? null : trimmed;
}
