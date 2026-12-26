import '../core/dates.dart';
import '../features/scan/domain/quantity.dart';
import '../features/scan/domain/scan_result.dart';

/// A receipt or proof that the demo "reads", and how the Scan screen offers it.
class PreparedScan {
  const PreparedScan({
    required this.title,
    required this.subtitle,
    required this.scan,
  });

  final String title;
  final String subtitle;
  final ScanResult scan;
}

/// The three samples, all made up. All of today, and never in the future.
List<PreparedScan> preparedScans(DateTime now) {
  DateTime ago(int minutes) {
    final time = truncateToMinute(now).subtract(Duration(minutes: minutes));
    return time.isBefore(dayOf(now)) ? dayOf(now) : time;
  }

  return [
    PreparedScan(
      title: 'Struk minimarket',
      subtitle: 'Empat barang dan pajak',
      scan: _scan(
        DocumentKind.receipt,
        merchant: 'Swalayan Contoh',
        occurredAt: ago(40),
        total: 198024,
        tax: 19624,
        items: [
          _item('Beras 5 kg', 78500),
          _item('Minyak goreng 2 L', 38900),
          _item('Sabun cuci piring', 14500, count: 2),
          _item('Sampo', 32000),
        ],
      ),
    ),
    PreparedScan(
      title: 'Bukti transfer BCA',
      subtitle: 'Dengan biaya admin',
      scan: _scan(
        DocumentKind.bcaTransfer,
        merchant: 'Budi Santoso',
        occurredAt: ago(20),
        total: 275000,
        adminFee: 2500,
        reference: 'CONTOH0001',
        transfer: (
          name: 'Budi Santoso',
          account: '••••1234',
          bank: 'Bank Contoh',
          note: 'Bayar arisan',
          status: 'Berhasil',
        ),
      ),
    ),
    PreparedScan(
      title: 'Bukti QRIS',
      subtitle: 'Bayar di kedai',
      scan: _scan(
        DocumentKind.qrisPayment,
        merchant: 'Kedai Contoh',
        occurredAt: ago(5),
        total: 35000,
        reference: 'CONTOH0002',
      ),
    ),
  ];
}

ScannedItem _item(String name, int price, {int count = 1}) => (
  name: name,
  quantity: count * kOneUnit,
  unitPrice: price,
  amount: count * price,
);

ScanResult _scan(
  DocumentKind kind, {
  required String merchant,
  required DateTime occurredAt,
  required int total,
  int tax = 0,
  List<ScannedItem> items = const [],
  int adminFee = 0,
  String? reference,
  ScannedTransfer transfer = (
    name: null,
    account: null,
    bank: null,
    note: null,
    status: null,
  ),
}) => ScanResult(
  extractionId: '',
  kind: kind,
  merchant: merchant,
  occurredAt: occurredAt,
  total: total,
  tax: tax,
  service: 0,
  discount: 0,
  rounding: 0,
  items: items,
  adminFee: adminFee,
  reference: reference,
  transfer: transfer,
  warnings: const {},
);
