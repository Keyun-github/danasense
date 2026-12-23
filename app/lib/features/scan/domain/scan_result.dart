import 'quantity.dart';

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
    required this.warnings,
  });

  /// Throws when [json] is not such an answer.
  factory ScanResult.fromJson(Map<String, Object?> json) {
    final draft = json['draft'] as Map<String, Object?>;
    final occurredAt = draft['occurred_at'] as String?;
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
  final Set<String> warnings;

  /// For the user, when this is not a receipt (spec §8.3); null when it is.
  String? get unsupportedMessage => switch (kind) {
    DocumentKind.receipt => null,
    DocumentKind.unknown =>
      'Ini tidak terlihat seperti struk. Coba foto lebih dekat dan terang.',
    DocumentKind.bcaTransfer || DocumentKind.qrisPayment =>
      'Bukti transfer dan QRIS belum didukung. Catat manual dulu.',
  };
}

/// A quantity outside what the app can show was misread, so it becomes 1.
int _thousandths(num quantity) {
  final scaled = quantity * kOneUnit;
  return scaled >= 1 && scaled <= kMaxQuantity ? scaled.round() : kOneUnit;
}
