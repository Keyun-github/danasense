# Phase 6 Part 2: CSV Export Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** From the account menu the user saves every transaction as one CSV file, in a place they pick, and the file is
either complete or not there.

**Architecture:** The transaction repository reads everything in pages and proves that it is complete. A function
without Flutter turns transactions, wallets and categories into the CSV text. A small Android class opens the system's
"save as" screen and writes the bytes straight into the chosen file. One class in between runs these in order.

**Tech Stack:** Flutter 3.50, Dart 3.14, Riverpod 3, Supabase, Kotlin (Storage Access Framework). No new packages.

**Spec:** `docs/superpowers/specs/2026-12-24-fase-6-budget-laporan-rilis-design.md` (§5, §6.4, §8.3, §9, §11, §13).

## Global Constraints

- Money is `int` rupiah, never `double`.
- UI text in Indonesian, exactly as given here. Code and comments in English.
- Material comes from `package:material_ui/material_ui.dart`. Existing v3 widgets and `AppColors` only.
- Repositories and the file saver throw `AppFailure` only.
- Dates and times are device-local, as in Riwayat.
- No temporary copy of the data on disk, and no log line, in Dart or in Kotlin.
- No change to the database, the cloud or `AndroidManifest.xml`: the "save as" screen needs no permission. Docker is not
  used.
- Text at 200% on a 320 dp phone never cuts off or overflows.
- No commits while working: the user tries the app first and then says when to commit. Branch `development`.

## Choices this plan adds to the spec

For the user to check while reading. Once approved, they are written into the spec in Task 5.

1. **`Jam` is written `10:07`, not `10.07`** (this changes §9). Google Sheets with American settings reads `10.10` as
   the number 10.1, and the time is lost. A colon is at worst shown as text, with nothing lost.
2. **A text of digits only gets the apostrophe too when it starts with `0` or is longer than 15 digits.** Spreadsheets
   turn such a reference number into a rounded number, `1,23457E+15`.
3. **The formula rule also covers a line feed and the full-width `＝ ＋ － ＠`**, which the OWASP list now names.
4. **Reading goes by transaction ID, not by "row 501 to 1000".** When another phone deletes a transaction during the
   export, row numbers shift: one transaction is skipped while the count still matches. By ID that cannot happen.
5. **The lines of every transaction must add up to its total.** This also notices missing lines, not only missing
   transactions.
6. **While it reads, "Menyiapkan CSV…" is shown at the bottom.** The rest of the app stays usable, and "Ekspor CSV"
   cannot be tapped a second time.
7. **If an unfinished file cannot be removed, the app says so:** `CSV gagal disimpan dan berkasnya belum lengkap. Hapus
   berkas itu, lalu coba lagi.`

## Review Focus

1. The user picks an existing, longer file to overwrite: on Android 10 and later the old end stays behind when the
   file is opened with mode `w`, and Google Drive refuses `wt`. Google recommends `rwt`
   (issuetracker.google.com/issues/180526528). → Task 3, emulator check `overwrite`.
2. Android closes the app while the "save as" screen is open: the screen has already made an empty file. It must be
   removed, but never a file that already had contents. → Task 3, emulator check `app closed`.
3. Another phone adds or deletes a transaction during the read. → Task 1 `a different count fails`, `the next page
   starts after the last ID`.
4. The user signs out, or another user signs in, during the read: nothing may be saved. → Task 4 `signed out while
   reading`.
5. The connection stops halfway and never answers: "Menyiapkan CSV…" must not stay forever. → Task 1 `a page that never
   comes`.

## File Structure

```
app/lib/features/transactions/
  domain/transaction.dart                       + referenceNo (then build_runner)
  data/transaction_repository.dart              + listAll
  data/supabase_transaction_repository.dart     + listAll, in pages
app/lib/features/export/
  domain/transactions_csv.dart                  transactionsCsv: the whole text, no Flutter
  data/file_saver.dart                          FileSaver, fileSaverProvider, ChannelFileSaver
  application/csv_export.dart                   CsvExport.run: read, build, save
  presentation/export_csv.dart                  exportCsv: messages on screen
app/lib/features/auth/presentation/account_button.dart   + "Ekspor CSV" above "Keluar"
app/lib/main.dart                               + fileSaverProvider override
app/android/app/src/main/kotlin/com/danasense/app/
  CsvSaver.kt                                   new: "save as" screen, writing, cleaning up
  MainActivity.kt                               connects the channel and passes on the result
app/test/features/export/                       transactions_csv, file_saver, csv_export, export_layout tests
app/test/helpers/fake_file_saver.dart           new; pumpApp gets `files:`
```

---

### Task 1: Read every transaction, or fail

**Files:** the three transaction files above; `test/features/supabase_repositories_test.dart`,
`test/helpers/fake_transaction_repository.dart`, `test/helpers/fixtures.dart` (`testTransaction(referenceNo:)`).

**Interfaces — produces:**

- `Transaction.referenceNo` (`String?`, optional, column `reference_no`). `listBetween` does not ask for it.
- `Future<List<Transaction>> TransactionRepository.listAll()` — every transaction with its lines, oldest first; ties by
  ID. Complete, or an `AppFailure`.
- `SupabaseTransactionRepository(client, {int pageSize = 500, Duration pageTimeout = const Duration(seconds: 30)})`.
- The fake: `listAll` returns `stored` oldest first and obeys `holdReads` and `listError`.

- [ ] **Step 1: Write the failing tests** in the repository test, with `pageSize: 2`. The mock server must pass on the
  `content-range` header of a response (`0-1/3` means three in total).

| Test | Asserts |
| --- | --- |
| `the next page starts after the last ID` | ids `a`, `b` then `c`: two requests; both `order=id.asc` and `limit=2`; the second has `id=gt.b`; only the first asks for the exact count (`Prefer: count=exact`) |
| `oldest first` | pages come by ID, the result is ordered by `occurredAt`, then ID |
| `the reference number is read` | `referenceNo` is `'123'`; `reference_no` is in `select` |
| `no transactions` | `0` in total: `[]` after one request |
| `a server that sends smaller pages` | total 3, one row per answer: three requests, three transactions |
| `a different count fails` | total 3, then an empty page after two rows: `AppFailure` with `Data berubah saat dibaca. Coba ekspor lagi.` |
| `missing lines fail` | an expense of 63000 with lines that add up to 43000: the same message |
| `a transfer has no lines` | is accepted |
| `a page that never comes` | with a `pageTimeout` of 10 ms: `Tidak ada koneksi internet. Coba lagi.` |

- [ ] **Step 2: Run** `flutter test test/features/supabase_repositories_test.dart`. Expected: fails to compile, `listAll`
  is not defined.
- [ ] **Step 3: Implement**, then `dart run build_runner build --delete-conflicting-outputs`. Read until the number of
  the first answer is reached or a page is empty. Everything runs inside `guardDb`.
- [ ] **Step 4: Run** the same command. Expected: all pass. `git status` shows no other generated file changed.

---

### Task 2: The CSV text

**Files:** Create `features/export/domain/transactions_csv.dart`. Test: `test/features/export/transactions_csv_test.dart`.

**Interfaces — produces:**

```dart
/// The whole file, starting with a byte order mark. A wallet or category that
/// is not in the lists is an [AppFailure]: a row is never written without its name.
String transactionsCsv({
  required List<Transaction> transactions,
  required List<Wallet> wallets,
  required List<Category> categories,
});
```

- [ ] **Step 1: Write the failing tests.** The first one pins the whole format:

```dart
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
    wallets: [testWallet(), testWallet(id: 'w2', name: 'GoPay')],
    categories: [
      testCategory(name: 'Makan'),
      testCategory(id: 'kopi', parentId: 'c1', name: 'Jajan'),
    ],
  );
  expect(
    csv,
    '\uFEFFTanggal;Jam;Jenis;Dompet;Dompet tujuan;Kategori;Sub-kategori;'
    'Keterangan;Toko/Penerima;Catatan;Jumlah;Sumber;No. referensi;ID transaksi\r\n'
    '2026-12-19;09:05;Pengeluaran;BCA;;Makan;Jajan;Kopi;Indomaret;Bulanan;43000;Struk;;t1\r\n'
    '2026-12-19;09:05;Pengeluaran;BCA;;Makan;;;Indomaret;Bulanan;20000;Struk;;t1\r\n'
    '2026-12-20;10:10;Pindah dana;BCA;GoPay;;;;;;100000;Bukti BCA;12345;t2\r\n',
  );
});
```

| Test | Asserts |
| --- | --- |
| special characters | `Kopi; "susu"` becomes `"Kopi; ""susu"""`; a comma, CR or LF inside a text also puts it in quotes |
| formulas | `=1+1` becomes `'=1+1`; the same for `+`, `-`, `@`, tab, CR, LF, `＝`, `＋`, `－`, `＠` as the first character; `a=1` is unchanged; it holds for wallet and category names, description, merchant, note and reference |
| a formula with a separator | `=A1;B1` becomes `"'=A1;B1"` |
| long numbers | `0812` becomes `'0812`; 16 digits get the apostrophe, 15 digits do not; `0` alone does not |
| amounts | `999999999999` is written in full; income is positive too |
| sources | `manual`, `receipt`, `bca_transfer`, `qris` are `Manual`, `Struk`, `Bukti BCA`, `QRIS` |
| a UTC time | is written in device time, across midnight and the year |
| archived wallet and category | plain names, without "(diarsipkan)" |
| an unknown wallet or category | throws `AppFailure` with `Data berubah saat dibaca. Coba ekspor lagi.` |

- [ ] **Step 2: Run** `flutter test test/features/export/transactions_csv_test.dart`. Expected: fails to compile.
- [ ] **Step 3: Implement** with a `StringBuffer`. One function makes a text cell (apostrophe first, then quotes); dates,
  amounts and IDs do not go through it. Dates and times with `DateFormat('yyyy-MM-dd')` and `DateFormat('HH:mm')`.
- [ ] **Step 4: Run** the same command. Expected: all pass.

---

### Task 3: Save a file on Android

**Files:** Create `features/export/data/file_saver.dart`, `CsvSaver.kt`. Modify `MainActivity.kt`, `main.dart`. Test:
`test/features/export/file_saver_test.dart`.

**Interfaces — produces:**

```dart
abstract class FileSaver {
  /// Lets the user pick a place for a CSV file and writes it there. False when
  /// they pick none. Throws [AppFailure] only.
  Future<bool> save(String name, Uint8List bytes);
}
final fileSaverProvider = Provider<FileSaver>(...); // overridden in main()
class ChannelFileSaver implements FileSaver { const ChannelFileSaver(); }
```

Channel `com.danasense.app/export`, method `save`, arguments `{'name': String, 'bytes': Uint8List}`. Answer `true` when
written, `false` when no place was picked, or an error with code `failed`, `partial` or `busy`.

- [ ] **Step 1: Write the failing Dart tests** with a mock channel.

| Android answers | `save` |
| --- | --- |
| `true` / `false` | returns the same; the name and bytes are sent unchanged |
| error `partial` | `CSV gagal disimpan dan berkasnya belum lengkap. Hapus berkas itu, lalu coba lagi.` |
| any other error, or no channel | `CSV gagal disimpan. Coba tempat lain.` |

- [ ] **Step 2: Run** `flutter test test/features/export/file_saver_test.dart`. Expected: fails to compile.
- [ ] **Step 3: Implement the Dart side.** Run the same command. Expected: all pass.
- [ ] **Step 4: Implement `class CsvSaver(private val activity: Activity)`** with `fun save(name: String, bytes:
  ByteArray, result: MethodChannel.Result)` and `fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?):
  Boolean` (true when the request was its own; otherwise `MainActivity` calls `super`). The rules:
  - `ACTION_CREATE_DOCUMENT`, `CATEGORY_OPENABLE`, type `text/csv`, `EXTRA_TITLE` = name.
  - A second `save` while one is open answers `busy`. No app can open the screen: `failed`.
  - Writing happens on another thread with mode `rwt`; the answer is given on the main thread, after the file is closed.
  - Writing fails: delete the document. Deleted: `failed`. Not deleted: `partial`.
  - Opening the file fails: delete it only when it is empty, so an existing file that was not touched yet stays.
  - A result arrives but nothing is being saved (Android closed the app in between): delete the document only when it is
    empty. Unknown size counts as not empty.
- [ ] **Step 5: Check on the emulator** with a temporary Dart entry point that saves sample text; no account is used.
  The entry point is deleted in Task 5.

| Check | How | Expected |
| --- | --- | --- |
| save | save to Downloads, read the file with `adb` | byte for byte the same (SHA-256), starts with `EF BB BF` |
| cancel | go back from the "save as" screen | `false`; no file |
| overwrite | choose an existing file that is twice as long | the same SHA-256 as a new file |
| app closed | "Don't keep activities" on, then save under a new name, and once over an existing file | no empty new file; the existing file is unchanged |
| cannot write | fill the storage, then save | `failed`, no file; the emulator's storage is freed afterwards |

  "Don't keep activities" is put back to what it was.

---

### Task 4: Export from the account menu

**Files:** Create `features/export/application/csv_export.dart`, `features/export/presentation/export_csv.dart`,
`test/helpers/fake_file_saver.dart`. Modify `account_button.dart`, `test/helpers/app_harness.dart`. Test:
`test/features/export/csv_export_test.dart`, `test/features/home/home_screen_test.dart`.

**Interfaces — consumes:** `listAll` (Task 1), `transactionsCsv` (Task 2), `FileSaver.save` (Task 3),
`WalletRepository.list()`, `CategoryRepository.list()`, `currentUserIdProvider`, `clockProvider`.

**Interfaces — produces:**

```dart
final csvExportProvider = Provider<CsvExport>(CsvExport.new);
class CsvExport {
  /// The number of transactions written; 0 when there are none. Null when the
  /// user picked no place, or is no longer the one who started it.
  Future<int?> run();
}
Future<void> exportCsv(BuildContext context, WidgetRef ref);
```

- [ ] **Step 1: Write the failing tests** for `run`.

| Test | Asserts |
| --- | --- |
| saves everything | returns 2; the file is `danasense-2026-12-19.csv`; the bytes start with `EF BB BF` and hold both IDs |
| names are read after the transactions | a category added while `listAll` waits is found |
| no transactions | returns 0; nothing is saved |
| cancelled | returns null |
| signed out while reading | returns null; nothing is saved; the same when another user has signed in |
| a failed read | throws that `AppFailure`; nothing is saved |

- [ ] **Step 2: Write the failing screen tests** in the home screen test.

| Situation | Expected on screen |
| --- | --- |
| "Akun" is tapped | `Ekspor CSV` above `Keluar`; `Keluar` still signs out |
| on an iPhone (`debugDefaultTargetPlatformOverride`) | only `Keluar` |
| reading | `Menyiapkan CSV…`; opening the menu again shows `Ekspor CSV` disabled |
| saved | `2 transaksi disimpan.` in place of `Menyiapkan CSV…` |
| cancelled | no message at all |
| no transactions | `Belum ada transaksi untuk diekspor.` |
| failed | the message of the `AppFailure`; exporting again works |
| another tab is opened while reading | the result is still shown |

- [ ] **Step 3: Run** both test files. Expected: fail to compile.
- [ ] **Step 4: Implement.** `AccountButton` becomes a `ConsumerStatefulWidget` that remembers whether an export runs; its
  menu uses an enum instead of `bool`. The reading message is a SnackBar without an end time, always hidden before the
  result is shown.
- [ ] **Step 5: Run** `flutter test`. Expected: all pass.

---

### Task 5: Look at it and write it down

- [ ] **Step 1: Layout test** (`export_layout_test.dart`): the menu and every message at 320 dp, text 200%, light and
  dark. Expected: no overflow, no text cut off.
- [ ] **Step 2: Look at it on the emulator** with sample data: menu, reading, saved, failed; light and dark, 100% and
  200%. Delete the temporary entry point.
- [ ] **Step 3: Documents.** The spec: §9 (`10:07`) and the seven choices. `PLAN.md`: Phase 6 checklist and the backup
  line in §12. `CLAUDE.md`: `features/export/`, the export channel, and `CsvSaver.kt`.
- [ ] **Step 4: The user tries it** with the real app and their own data: export to the phone and to Google Drive, open the
  file in the spreadsheet app they use, and compare the number of transactions and one split receipt with Riwayat. This
  is the only check of Excel and Google Sheets: neither can be tested here. If the columns do not separate or a time looks
  wrong, the format is changed before the commit.

## Final checks

- [ ] `flutter analyze` and `flutter test`; `deno task test` — Expected: no issues; all pass.
- [ ] `git diff` of `pubspec.yaml`, `AndroidManifest.xml` and `supabase/` is empty; `git status --short` shows no
  temporary entry point, no CSV file and no `env/dev.json`.
- [ ] `grep` finds no `Log.`, `print` or `debugPrint` and no temporary file in the new code.
- [ ] Review the whole diff against this plan and the spec, §5 and §9 in particular.
- [ ] Report to the user, with what was not tested. Commit when they ask for it. Then the plan for Part 3.

## Not in this part

Importing a CSV, exporting wallets' opening balances or budgets, choosing a period, automatic or scheduled export,
export on an iPhone, and the release build.
