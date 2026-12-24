import 'package:intl/intl.dart';

import '../../../core/errors.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';
import '../../wallets/domain/wallet.dart';

const _header = [
  'Tanggal',
  'Jam',
  'Jenis',
  'Dompet',
  'Dompet tujuan',
  'Kategori',
  'Sub-kategori',
  'Keterangan',
  'Toko/Penerima',
  'Catatan',
  'Jumlah',
  'Sumber',
  'No. referensi',
  'ID transaksi',
];

/// The database's `transaction_source` in words.
const _sources = {
  'manual': 'Manual',
  'receipt': 'Struk',
  'bca_transfer': 'Bukti BCA',
  'qris': 'QRIS',
};

/// The whole CSV file, starting with a byte order mark: one row per line of a
/// transaction, and one for a transfer. Excel with Indonesian settings reads
/// semicolons as columns.
///
/// Throws [changedWhileReading] for a wallet or category that is not in the
/// lists: a row is never written without its name.
String transactionsCsv({
  required List<Transaction> transactions,
  required List<Wallet> wallets,
  required List<Category> categories,
}) {
  final walletNames = {for (final w in wallets) w.id: w.name};
  final categoriesById = {for (final c in categories) c.id: c};
  final date = DateFormat('yyyy-MM-dd');
  final time = DateFormat('HH:mm');

  String wallet(String id) => walletNames[id] ?? (throw changedWhileReading);
  Category category(String id) =>
      categoriesById[id] ?? (throw changedWhileReading);

  final csv = StringBuffer('\uFEFF');
  void addRow(List<String> cells) => csv.write('${cells.join(';')}\r\n');

  addRow(_header);
  for (final t in transactions) {
    final at = t.occurredAt.toLocal();
    void add(int amount, {TransactionLine? line}) {
      final own = line == null ? null : category(line.categoryId);
      final parentId = own?.parentId;
      final parent = parentId == null ? own : category(parentId);
      addRow([
        date.format(at),
        time.format(at),
        t.type.label,
        _text(wallet(t.walletId)),
        _text(switch (t.toWalletId) {
          null => null,
          final id => wallet(id),
        }),
        _text(parent?.name),
        _text(parentId == null ? null : own?.name),
        _text(line?.description),
        _text(t.merchantOrParty),
        _text(t.note),
        '$amount',
        _sources[t.source] ?? _text(t.source),
        _text(t.referenceNo),
        t.id,
      ]);
    }

    if (t.type == TransactionType.transfer) {
      add(t.totalAmount);
    } else {
      for (final line in t.lines) {
        add(line.amount, line: line);
      }
    }
  }
  return csv.toString();
}

/// What makes a spreadsheet run a text as a formula (OWASP, CSV injection).
/// Names of shops come from pictures, so they can hold anything.
final _formula = RegExp('^[=+\\-@\t\r\n＝＋－＠]');

/// Digits that a spreadsheet would change: it drops a zero at the start, and
/// rounds after 15 digits.
final _fragileNumber = RegExp(r'^(0\d+|\d{16,})$');

final _needsQuotes = RegExp('[;,"\r\n]');

/// A cell for text. An apostrophe in front makes a spreadsheet keep it as text.
String _text(String? value) {
  if (value == null) return '';
  final safe = _formula.hasMatch(value) || _fragileNumber.hasMatch(value)
      ? "'$value"
      : value;
  return _needsQuotes.hasMatch(safe) ? '"${safe.replaceAll('"', '""')}"' : safe;
}
