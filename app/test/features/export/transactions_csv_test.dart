import 'package:danasense/core/errors.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/export/domain/transactions_csv.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  /// The CSV rows without the byte order mark and the header.
  List<String> rows(
    List<Transaction> transactions, {
    List<Wallet>? wallets,
    List<Category>? categories,
  }) {
    final csv = transactionsCsv(
      transactions: transactions,
      wallets: wallets ?? [testWallet()],
      categories: categories ?? [testCategory(name: 'Makan')],
    );
    return csv.split('\r\n').sublist(1)..removeLast();
  }

  /// How [text] is written as a description.
  String cell(String text) {
    final row = rows([
      testTransaction(lines: [testLine(description: text)]),
    ]).single;
    const before = '2026-12-19;12:00;Pengeluaran;BCA;;Makan;;';
    const after = ';;;25000;Manual;;t1';
    expect(row, startsWith(before));
    expect(row, endsWith(after));
    return row.substring(before.length, row.length - after.length);
  }

  test('one row per line, one row for a transfer', () {
    final csv = transactionsCsv(
      transactions: [
        testTransaction(
          occurredAt: DateTime(2026, 12, 19, 9, 5),
          merchantOrParty: 'Indomaret',
          note: 'Bulanan',
          source: 'receipt',
          lines: [
            testLine(categoryId: 'kopi', description: 'Kopi', amount: 43000),
            testLine(id: 'l2', amount: 20000, sortOrder: 1),
          ],
        ),
        testTransaction(
          id: 't2',
          type: TransactionType.transfer,
          toWalletId: 'w2',
          occurredAt: DateTime(2026, 12, 20, 10, 10),
          transferAmount: 100000,
          source: 'bca_transfer',
          referenceNo: '12345',
        ),
      ],
      wallets: [
        testWallet(),
        testWallet(id: 'w2', name: 'GoPay'),
      ],
      categories: [
        testCategory(name: 'Makan'),
        testCategory(id: 'kopi', parentId: 'c1', name: 'Jajan'),
      ],
    );
    expect(
      csv,
      '\uFEFFTanggal;Jam;Jenis;Dompet;Dompet tujuan;Kategori;Sub-kategori;'
      'Keterangan;Toko/Penerima;Catatan;Jumlah;Sumber;No. referensi;'
      'ID transaksi\r\n'
      '2026-12-19;09:05;Pengeluaran;BCA;;Makan;Jajan;Kopi;Indomaret;Bulanan;'
      '43000;Struk;;t1\r\n'
      '2026-12-19;09:05;Pengeluaran;BCA;;Makan;;;Indomaret;Bulanan;'
      '20000;Struk;;t1\r\n'
      '2026-12-20;10:10;Pindah dana;BCA;GoPay;;;;;;'
      '100000;Bukti BCA;12345;t2\r\n',
    );
  });

  test('special characters are quoted', () {
    expect(cell('Kopi; "susu"'), '"Kopi; ""susu"""');
    expect(cell('Kopi, susu'), '"Kopi, susu"');
    expect(cell('Kopi\nsusu'), '"Kopi\nsusu"');
    expect(cell('Kopi\rsusu'), '"Kopi\rsusu"');
    expect(cell('Kopi susu'), 'Kopi susu');
  });

  test('a text never runs as a formula', () {
    for (final first in ['=', '+', '-', '@', '\t', '＝', '＋', '－', '＠']) {
      expect(cell('${first}1+1'), "'${first}1+1");
    }
    expect(cell('\r=1'), '"\'\r=1"');
    expect(cell('\n=1'), '"\'\n=1"');
    expect(cell('a=1'), 'a=1');
    expect(cell('=A1;B1'), '"\'=A1;B1"');
  });

  test('the formula rule holds for every text', () {
    final row = rows(
      [
        testTransaction(
          merchantOrParty: '=m',
          note: '=n',
          referenceNo: '=r',
          lines: [testLine(categoryId: 'sub', description: '=d')],
        ),
      ],
      wallets: [testWallet(name: '=w')],
      categories: [
        testCategory(name: '=c'),
        testCategory(id: 'sub', parentId: 'c1', name: '=s'),
      ],
    ).single;
    expect(
      row,
      "2026-12-19;12:00;Pengeluaran;'=w;;'=c;'=s;'=d;'=m;'=n;25000;Manual;"
      "'=r;t1",
    );
    final transfer = rows(
      [testTransaction(type: TransactionType.transfer, toWalletId: 'w2')],
      wallets: [
        testWallet(),
        testWallet(id: 'w2', name: '=w'),
      ],
    ).single;
    expect(transfer, contains(";BCA;'=w;"));
  });

  test('long numbers stay complete', () {
    expect(cell('0812'), "'0812");
    expect(cell('1234567890123456'), "'1234567890123456");
    expect(cell('123456789012345'), '123456789012345');
    expect(cell('0'), '0');
    expect(cell('0812 34'), '0812 34');
  });

  test('amounts are whole and positive', () {
    final row = rows(
      [
        testTransaction(
          type: TransactionType.income,
          lines: [testLine(amount: 999999999999)],
        ),
      ],
      categories: [testCategory(name: 'Gaji', type: CategoryType.income)],
    ).single;
    expect(
      row,
      '2026-12-19;12:00;Pemasukan;BCA;;Gaji;;;;;999999999999;Manual;;t1',
    );
  });

  test('the source in words', () {
    final list = rows([
      for (final source in ['manual', 'receipt', 'bca_transfer', 'qris'])
        testTransaction(source: source),
    ]);
    expect(list.map((row) => row.split(';')[11]), [
      'Manual',
      'Struk',
      'Bukti BCA',
      'QRIS',
    ]);
  });

  test('dates and times are those of the phone', () {
    final local = DateTime(2027, 1, 1, 0, 30);
    final row = rows([testTransaction(occurredAt: local.toUtc())]).single;
    expect(row, startsWith('2027-01-01;00:30;'));
  });

  test('archived wallets and categories have their plain names', () {
    final row = rows(
      [testTransaction()],
      wallets: [testWallet(archived: true)],
      categories: [testCategory(name: 'Makan', archived: true)],
    ).single;
    expect(row, contains(';BCA;;Makan;'));
  });

  test('an unknown wallet or category fails', () {
    final fails = throwsA(
      isA<AppFailure>().having(
        (f) => f.message,
        'message',
        'Data berubah saat dibaca. Coba ekspor lagi.',
      ),
    );
    final unknownParent = testCategory(parentId: 'gone');
    expect(() => rows([testTransaction()], wallets: []), fails);
    expect(() => rows([testTransaction()], categories: []), fails);
    expect(() => rows([testTransaction()], categories: [unknownParent]), fails);
    expect(
      () => rows([
        testTransaction(type: TransactionType.transfer, toWalletId: 'gone'),
      ]),
      fails,
    );
  });
}
