import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_draft.dart';
import 'allocation.dart';
import 'quantity.dart';
import 'scan_result.dart';

part 'receipt_draft.freezed.dart';

/// The longest item or shop name, in letters.
const int kMaxNameLength = 80;

/// Up to this many rupiah the sum may differ from the total.
const int _tolerance = 100;

/// Values the user should check because the AI was not sure.
enum Doubt { total, date, items }

enum ReceiptStatus {
  noTotal,

  /// The items and extras add up to the total.
  matches,

  /// They do not: the user corrects a number or accepts the total.
  differs,

  /// The user accepted the total for exactly this difference.
  accepted,
}

/// One item as printed: [amount] is its line total, without tax.
@Freezed(toJson: false, fromJson: false)
abstract class ReceiptItem with _$ReceiptItem {
  const factory ReceiptItem({
    /// Identifies the item on screen; never stored.
    required int key,
    required String name,

    /// In thousandths.
    required int quantity,
    int? unitPrice,

    /// 0 for a free item, below 0 for a returned one.
    required int amount,
    String? categoryId,
    @Default(false) bool doubtful,
  }) = _ReceiptItem;

  const ReceiptItem._();

  /// Only an item with a price becomes a transaction line.
  bool get needsCategory => amount > 0;

  /// `2 × 25.000` when that is exactly [amount], `2 ×` when it is not. Null for
  /// a quantity of 1.
  String? get quantityLabel {
    if (quantity == kOneUnit) return null;
    final count = '${formatQuantity(quantity)} ×';
    final price = unitPrice;
    final exact =
        price != null &&
        BigInt.from(quantity) * BigInt.from(price) ==
            BigInt.from(amount) * BigInt.from(kOneUnit);
    return exact
        ? '$count ${formatRupiah(price).replaceFirst('Rp', '')}'
        : count;
  }
}

/// What "Periksa struk" shows, and its rules (spec §7.2, §9). Prices stay as
/// printed here; tax, service, discount, rounding and an accepted difference
/// are spread over the items only in [toTransaction].
@Freezed(toJson: false, fromJson: false)
abstract class ReceiptDraft with _$ReceiptDraft {
  const factory ReceiptDraft({
    @Default('') String merchant,
    required DateTime occurredAt,
    String? walletId,
    required List<ReceiptItem> items,
    @Default(0) int tax,
    @Default(0) int service,

    /// Lowers the total; never below 0.
    @Default(0) int discount,

    /// May be below 0.
    @Default(0) int rounding,

    /// What the user paid.
    int? total,
    @Default('') String note,

    /// The [difference] the user accepted with "Pakai total".
    int? acceptedDifference,
    @Default({}) Set<Doubt> doubts,
    @Default(false) bool possibleDuplicate,
  }) = _ReceiptDraft;

  const ReceiptDraft._();

  /// The first state of the screen (spec §7.3).
  factory ReceiptDraft.fromScan(
    ScanResult scan, {
    required DateTime now,
    required String? walletId,
  }) {
    final merchant = _short(scan.merchant ?? '');
    final total = scan.total;
    final warnings = scan.warnings;
    // Without items the whole total is one item, so extras would count twice.
    final onlyTotal = scan.items.isEmpty;
    return ReceiptDraft(
      merchant: merchant,
      occurredAt: scan.occurredAt ?? truncateToMinute(now),
      walletId: walletId,
      total: total,
      tax: onlyTotal ? 0 : math.max(0, scan.tax),
      service: onlyTotal ? 0 : math.max(0, scan.service),
      // A tax or service below zero lowers the total, as a discount does.
      discount: onlyTotal
          ? 0
          : scan.discount -
                math.min<int>(0, scan.tax) -
                math.min<int>(0, scan.service),
      rounding: onlyTotal ? 0 : scan.rounding,
      items: [
        for (final (index, item) in scan.items.indexed)
          ReceiptItem(
            key: index,
            name: _short(item.name),
            quantity: item.quantity,
            unitPrice: item.unitPrice,
            amount: item.amount,
            doubtful: warnings.contains('ITEM_MISMATCH:$index'),
          ),
        if (onlyTotal && total != null && total > 0)
          ReceiptItem(
            key: 0,
            name: merchant.isEmpty ? 'Belanja' : merchant,
            quantity: kOneUnit,
            amount: total,
          ),
      ],
      doubts: {
        if (warnings.contains('LOW_CONFIDENCE:total')) Doubt.total,
        if (scan.occurredAt == null ||
            warnings.contains('LOW_CONFIDENCE:occurred_at') ||
            warnings.contains('DATE_SUSPICIOUS'))
          Doubt.date,
        if (warnings.contains('LOW_CONFIDENCE:items')) Doubt.items,
      },
      possibleDuplicate: warnings.contains('POSSIBLE_DUPLICATE'),
    );
  }

  int get _itemSum => items.fold(0, (sum, item) => sum + item.amount);

  bool get hasExtras =>
      tax != 0 || service != 0 || discount != 0 || rounding != 0;

  /// What the total should be, by the items and extras.
  int get computed => _itemSum + tax + service + rounding - discount;

  /// Above 0 when the items and extras fall short of the total.
  int get difference => (total ?? 0) - computed;

  ReceiptStatus get status {
    if ((total ?? 0) <= 0) return ReceiptStatus.noTotal;
    if (difference.abs() <= _tolerance) return ReceiptStatus.matches;
    return acceptedDifference == difference
        ? ReceiptStatus.accepted
        : ReceiptStatus.differs;
  }

  /// The first reason "Simpan" is locked, for the user to read. Null when the
  /// receipt can be saved.
  String? get problem {
    switch (status) {
      case ReceiptStatus.noTotal:
        return 'Isi total yang kamu bayar.';
      case ReceiptStatus.differs:
        return '${hasExtras ? 'Barang + pajak' : 'Barang'} '
            '${formatRupiah(computed)}, '
            '${difference > 0 ? 'kurang' : 'lebih'} '
            '${formatRupiah(difference.abs())}';
      case ReceiptStatus.matches || ReceiptStatus.accepted:
        break;
    }
    if (!items.any((item) => item.needsCategory)) {
      return 'Tambah minimal satu barang yang harganya lebih dari Rp0.';
    }
    final open = items
        .where((item) => item.needsCategory && item.categoryId == null)
        .length;
    if (open > 0) return '$open barang belum punya kategori';
    return walletId == null ? 'Pilih dompet.' : null;
  }

  /// "Pakai total": the difference, as it is now, goes to the items.
  ReceiptDraft acceptTotal() => copyWith(acceptedDifference: difference);

  ReceiptDraft undoAccept() => copyWith(acceptedDifference: null);

  /// The user has looked at a doubtful value.
  ReceiptDraft checked(Doubt doubt) =>
      copyWith(doubts: {...doubts}..remove(doubt));

  /// The user has looked at an item, and so at the list it is in.
  ReceiptDraft itemChecked(int key) => checked(Doubt.items).copyWith(
    items: [
      for (final item in items)
        item.key == key ? item.copyWith(doubtful: false) : item,
    ],
  );

  /// Gives the items with these keys a category; without keys every item that
  /// needs one.
  ReceiptDraft withCategory(Set<int> itemKeys, String categoryId) => copyWith(
    items: [
      for (final item in items)
        (itemKeys.isEmpty ? item.needsCategory : itemKeys.contains(item.key))
            ? item.copyWith(categoryId: categoryId)
            : item,
    ],
  );

  /// Replaces the item with the same key, or adds [item] at the end.
  ReceiptDraft putItem(ReceiptItem item) {
    final isNew = !items.any((old) => old.key == item.key);
    return copyWith(
      items: [
        for (final old in items) old.key == item.key ? item : old,
        if (isNew) item,
      ],
    );
  }

  ReceiptDraft removeItem(int key) => copyWith(
    items: [
      for (final item in items)
        if (item.key != key) item,
    ],
  );

  /// A key that no item has.
  int get nextKey =>
      items.fold(0, (next, item) => math.max(next, item.key + 1));

  /// The expense to record: its lines add up to exactly [total]. Only for a
  /// receipt without a [problem].
  TransactionDraft toTransaction() {
    final shares = allocate(total!, [for (final item in items) item.amount]);
    return TransactionDraft(
      type: TransactionType.expense,
      walletId: walletId,
      occurredAt: occurredAt,
      merchant: merchant,
      note: note,
      lines: [
        for (final (index, item) in items.indexed)
          if (shares[index] > 0)
            LineDraft(
              categoryId: item.categoryId,
              amount: shares[index],
              description: item.name,
            ),
      ],
    );
  }

  /// Arguments of the `save_receipt_transaction` RPC. Safe to send again with
  /// the same [id].
  Map<String, Object?> toSaveParams(String id, String extractionId) {
    final transaction = toTransaction().toUpdateParams(id);
    return {
      for (final name in const [
        'p_id',
        'p_wallet_id',
        'p_occurred_at',
        'p_lines',
        'p_merchant_or_party',
        'p_note',
      ])
        name: transaction[name],
      'p_extraction_id': extractionId,
      'p_final': toFinalJson(),
    };
  }

  /// `extractions.final_json`: this screen at the moment of saving, with the
  /// printed prices. Compared with the AI's reading to measure its accuracy
  /// (`FinalReceipt` in tools/eval/score_scans.ts).
  Map<String, Object?> toFinalJson() => {
    'doc_type': 'receipt',
    'merchant_or_party': merchant.trim().isEmpty ? null : merchant.trim(),
    'occurred_at': _jakartaMinute(occurredAt),
    'total': total,
    'items': [
      for (final item in items) {'name': item.name, 'amount': item.amount},
    ],
    'tax': tax,
    'service_charge': service,
    'discount': discount,
    'rounding': rounding,
    'accepted_difference': status == ReceiptStatus.accepted ? difference : 0,
  };
}

String _short(String name) =>
    String.fromCharCodes(name.runes.take(kMaxNameLength));

/// `2026-12-23T12:40` in WIB, the clock printed on the receipt, whatever the
/// phone's time zone.
String _jakartaMinute(DateTime time) => time
    .toUtc()
    .add(const Duration(hours: 7))
    .toIso8601String()
    .substring(0, 16);
