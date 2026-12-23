import 'package:danasense/features/scan/domain/receipt_draft.dart';
import 'package:danasense/features/scan/domain/scan_result.dart';

/// What the server answers for the receipt drawn in the spec (§7.2): Warung
/// Sari, 23 Dec 2026 12.40 WIB, Rp92.900. The items and the tax are Rp900
/// short of the total. Named arguments replace fields of the draft.
Map<String, Object?> warungSariJson({
  Map<String, Object?> draft = const {},
  List<String> warnings = const ['TOTAL_MISMATCH'],
}) => {
  'extraction_id': 'e1',
  'warnings': warnings,
  'draft': {
    'doc_type': 'receipt',
    'merchant_or_party': 'Warung Sari',
    'occurred_at': '2026-12-23T12:40:00+07:00',
    'currency': 'IDR',
    'items': [
      {'name': 'Nasi ayam', 'qty': 2, 'unit_price': 25000, 'amount': 50000},
      {'name': 'Shampo', 'qty': 1, 'unit_price': null, 'amount': 32000},
    ],
    'discount': 0,
    'tax': 10000,
    'service_charge': 0,
    'rounding': 0,
    'admin_fee': 0,
    'total': 92900,
    'reference_no': null,
    'payment_app': null,
    'transfer': <String, Object?>{},
    'field_confidence': <String, Object?>{},
    ...draft,
  },
};

ScanResult warungSari({
  Map<String, Object?> draft = const {},
  List<String> warnings = const ['TOTAL_MISMATCH'],
}) => ScanResult.fromJson(warungSariJson(draft: draft, warnings: warnings));

/// The review screen's first state for [scan] (Warung Sari unless given).
ReceiptDraft testReceipt({ScanResult? scan, String? walletId = 'w1'}) =>
    ReceiptDraft.fromScan(
      scan ?? warungSari(),
      now: DateTime(2026, 12, 23, 14, 5, 30),
      walletId: walletId,
    );
