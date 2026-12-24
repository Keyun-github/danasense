import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/scan/domain/proof_draft.dart';
import 'package:danasense/features/scan/domain/scan_result.dart';

import 'fixtures.dart';

/// What the server answers for the BCA proof drawn in the spec (§7.2):
/// Rp250.000 and a fee of Rp2.500 to Budi Santoso, 23 Dec 2026 12.40 WIB.
/// Named arguments replace fields of the draft and of its `transfer`.
Map<String, Object?> bcaProofJson({
  Map<String, Object?> draft = const {},
  Map<String, Object?> transfer = const {},
  List<String> warnings = const [],
}) => {
  'extraction_id': 'e2',
  'warnings': warnings,
  'draft': {
    'doc_type': 'bca_transfer',
    'merchant_or_party': 'Budi Santoso',
    'occurred_at': '2026-12-23T12:40:00+07:00',
    'currency': 'IDR',
    'items': <Object?>[],
    'discount': 0,
    'tax': 0,
    'service_charge': 0,
    'rounding': 0,
    'admin_fee': 2500,
    'total': 250000,
    'reference_no': '2612 2312 4000 0042',
    'payment_app': null,
    'transfer': {
      'bca_format': 'm-BCA',
      'to_account': '••••1234',
      'to_name': 'Budi Santoso',
      'to_bank': 'BCA',
      'note': 'Bayar kos',
      'transfer_service': null,
      'status': 'Berhasil',
      ...transfer,
    },
    'field_confidence': <String, Object?>{},
    ...draft,
  },
};

/// Rp35.000 at Kopi Pagi, at the same time.
Map<String, Object?> qrisProofJson({
  Map<String, Object?> draft = const {},
  List<String> warnings = const [],
}) => {
  ...bcaProofJson(
    warnings: warnings,
    draft: {
      'doc_type': 'qris_payment',
      'merchant_or_party': 'Kopi Pagi',
      'admin_fee': 0,
      'total': 35000,
      'reference_no': 'QR1',
      'payment_app': 'GoPay',
      'transfer': <String, Object?>{
        for (final name in [
          'bca_format',
          'to_account',
          'to_name',
          'to_bank',
          'note',
          'transfer_service',
          'status',
        ])
          name: null,
      },
      ...draft,
    },
  ),
  'extraction_id': 'e3',
};

ScanResult bcaProof({
  Map<String, Object?> draft = const {},
  Map<String, Object?> transfer = const {},
  List<String> warnings = const [],
}) => ScanResult.fromJson(
  bcaProofJson(draft: draft, transfer: transfer, warnings: warnings),
);

ScanResult qrisProof({
  Map<String, Object?> draft = const {},
  List<String> warnings = const [],
}) => ScanResult.fromJson(qrisProofJson(draft: draft, warnings: warnings));

final proofCategories = [
  testCategory(id: 'kos', name: 'Tagihan'),
  testCategory(id: 'bank', name: 'Biaya bank', sortOrder: 1),
];

/// The review screen's first state for [scan] (the BCA proof unless given).
ProofDraft testProof({
  ScanResult? scan,
  String? walletId = 'w1',
  String? feeCategoryId = 'bank',
  List<Category>? categories,
}) => ProofDraft.fromScan(
  scan ?? bcaProof(),
  now: DateTime(2026, 12, 23, 14, 5, 30),
  walletId: walletId,
  feeCategoryId: feeCategoryId,
  categories: categories ?? proofCategories,
);
