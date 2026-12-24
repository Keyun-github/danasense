import 'quantity.dart';

/// The longest item, shop or recipient name, in letters.
const int kMaxNameLength = 80;

/// The longest note, in letters.
const int kMaxNoteLength = 200;

/// Cuts off what does not fit in the field of the review screens.
String shortText(String text, [int length = kMaxNameLength]) =>
    String.fromCharCodes(text.runes.take(length));

enum DocumentKind {
  receipt('receipt'),
  bcaTransfer('bca_transfer'),
  qrisPayment('qris_payment'),
  unknown('unknown');

  const DocumentKind(this.code);

  /// `doc_type` in the server's draft.
  final String code;
}

typedef ScannedItem = ({String name, int quantity, int? unitPrice, int amount});

/// What a BCA proof says about the recipient. The server has already hidden
/// all but the last 4 digits of the account.
typedef ScannedTransfer = ({
  String? name,
  String? account,
  String? bank,
  String? note,
  String? status,
});

/// What the `extract-document` function answers: the reading, already cleaned
/// by the server, and its warnings.
class ScanResult {
  const ScanResult({
    required this.extractionId,
    required this.kind,
    required this.merchant,
    required this.occurredAt,
    required this.total,
    required this.tax,
    required this.service,
    required this.discount,
    required this.rounding,
    required this.items,
    required this.adminFee,
    required this.reference,
    required this.transfer,
    required this.warnings,
  });

  /// Throws when [json] is not such an answer.
  factory ScanResult.fromJson(Map<String, Object?> json) {
    final draft = json['draft'] as Map<String, Object?>;
    final occurredAt = draft['occurred_at'] as String?;
    final transfer = draft['transfer'] as Map<String, Object?>;
    return ScanResult(
      extractionId: json['extraction_id'] as String,
      kind: DocumentKind.values.firstWhere(
        (kind) => kind.code == draft['doc_type'],
        orElse: () => DocumentKind.unknown,
      ),
      merchant: draft['merchant_or_party'] as String?,
      occurredAt: occurredAt == null ? null : DateTime.parse(occurredAt),
      total: draft['total'] as int?,
      tax: draft['tax'] as int,
      service: draft['service_charge'] as int,
      discount: draft['discount'] as int,
      rounding: draft['rounding'] as int,
      items: [
        for (final item
            in (draft['items'] as List).cast<Map<String, Object?>>())
          (
            name: item['name'] as String,
            quantity: _thousandths(item['qty'] as num),
            unitPrice: item['unit_price'] as int?,
            amount: item['amount'] as int,
          ),
      ],
      adminFee: draft['admin_fee'] as int,
      reference: draft['reference_no'] as String?,
      transfer: (
        name: transfer['to_name'] as String?,
        account: transfer['to_account'] as String?,
        bank: transfer['to_bank'] as String?,
        note: transfer['note'] as String?,
        status: transfer['status'] as String?,
      ),
      warnings: {...(json['warnings'] as List).cast<String>()},
    );
  }

  final String extractionId;
  final DocumentKind kind;
  final String? merchant;
  final DateTime? occurredAt;
  final int? total;
  final int tax;
  final int service;

  /// Never below zero: it lowers the total.
  final int discount;

  /// May be below zero.
  final int rounding;
  final List<ScannedItem> items;

  /// Not part of [total]. May be below zero when it was misread.
  final int adminFee;
  final String? reference;
  final ScannedTransfer transfer;
  final Set<String> warnings;

  /// This proof is a transaction already; it must not be saved again.
  bool get alreadyRecorded => warnings.contains('ALREADY_RECORDED');

  /// For the user, when this is no document the app knows; null when it is.
  String? get unsupportedMessage => kind != DocumentKind.unknown
      ? null
      : 'Ini tidak terlihat seperti struk, bukti transfer BCA, atau bukti '
            'QRIS. Coba foto yang lebih jelas atau catat manual.';
}

/// A quantity outside what the app can show was misread, so it becomes 1.
int _thousandths(num quantity) {
  final scaled = quantity * kOneUnit;
  return scaled >= 1 && scaled <= kMaxQuantity ? scaled.round() : kOneUnit;
}
