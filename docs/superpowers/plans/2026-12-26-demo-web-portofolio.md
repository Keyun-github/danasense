# Web Demo for the Portfolio Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One link opens DanaSense in a browser, without an account, filled with invented data that a visitor can change.

**Architecture:** The demo is the same app with its own entry point, `lib/main_demo.dart`. Every repository is replaced
by one that works on a `DemoStore` in memory and keeps the rules the database normally keeps. Shared screens only ask
`demoModeProvider`, which is null in the Android app. GitHub Actions builds the page from `main` and puts it on GitHub
Pages.

**Tech Stack:** Flutter 3.50.3, Dart 3.14, Riverpod 3, go_router 18, `package:web` 1.1 (already in the lock file through
other packages), Playwright (only for our own checks), GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-26-demo-web-portofolio-design.md`

## Global Constraints

- Money is `int` rupiah, never `double`.
- UI text in Indonesian, exactly as given here. Code and comments in English.
- Material comes from `package:material_ui/material_ui.dart`. Existing v3 widgets, `AppColors` and `AppTypography` only.
- Demo repositories throw `AppFailure` only, with the app's own texts (`_messages` in `lib/core/errors.dart`).
- Nothing outside `lib/demo/` and `lib/main_demo.dart` imports from `lib/demo/`. `lib/main.dart` does not change.
- No Supabase address, key, Client ID, real person, real shop or user email in the demo.
- The page may contact only its own address. The one allowed console error is the blocked
  `https://accounts.google.com/gsi/client`.
- No change to the database, the server or anything under `app/android/`.
- Text at 200% on a 320 dp phone never cuts off or overflows.
- **Nothing goes online in this plan.** No push to `main`, no change in the repo settings. That needs the user's yes.

## Choices this plan adds to the spec

For the user to check while reading. Once approved, they are written into the spec in Task 7.

1. **The three sample pictures are drawn by the demo itself, not stored as image files.** The date on the picture then
   follows today, like the rest of the data, and the picture always says the same as the reading. Tried in the browser:
   it works. The Android app contains neither pictures nor drawing code.
2. **The browser's back button in "Periksa struk" closes the screen without asking "Buang hasil scan?".** Found while
   trying it; the ✕ button still asks. In the demo nothing real is lost, and the sample can be opened again.
3. **The admin fee of the monthly GoPay top-up is in "Lain-lain"**, so the BCA sample starts with that category filled
   in. That shows decision D2 (the category is remembered).
4. **The checks in a real browser are run by Claude before asking to go online**, not by GitHub on every change. GitHub
   runs `flutter analyze` and all app tests.

## Review Focus

1. The demo is opened just after midnight on the 1st: no transaction in the future, and "today" may not slip into last
   month. → Task 5 `right after midnight on the first`.
2. A visitor saves a sample, deletes it in Riwayat, and opens the sample again: it is new again, not "sudah tercatat".
   → Task 4 `a deleted proof can be saved again`.
3. A visitor deletes or archives the category remembered for admin fees, then opens the BCA sample: the category is
   simply empty. → Task 4 `the fee category is forgotten with its category`.
4. The browser's back button during "Membuka hasil contoh…" or with a sheet open above Periksa: back at Beranda, no
   error, nothing left hanging. → Task 6 browser check `back`.
5. An iPhone or a Mac: "Ekspor CSV" is hidden outside Android today. In the demo it must be there. → Task 1 `the account
   menu in the demo, also on an iPhone`.

## File Structure

```
app/lib/app/demo_mode.dart                     new: DemoMode, DemoSample, demoModeProvider (null in the real app)
app/lib/app/app.dart                           drag with the mouse in the demo
app/lib/features/home/home_screen.dart         demo row and closing sentence
app/lib/features/auth/presentation/account_button.dart   menu of the demo
app/lib/features/scan/presentation/scan_screen.dart      samples instead of photo buttons
app/lib/main_demo.dart                         new: entry point of the demo
app/lib/demo/
  demo_store.dart                              DemoStore, breakRule: the data, and balances
  demo_wallets.dart  demo_transactions.dart  demo_reports.dart
  demo_categories.dart  demo_budgets.dart  demo_scans.dart      one repository each, with its rules
  prepared_scans.dart                          the three samples: what they say
  sample_photo.dart                            draws a sample as a PNG
  demo_seed.dart                               demoSeed(now): the invented data
  demo_app.dart                                buildDemoApp, DemoAuthRepository, DemoSharedPhotoSource
  browser.dart                                 the only file with package:web: BrowserFileSaver, openSourcePage
app/web/                                       new: index.html, splash.js, favicon.png, og.png
app/test/demo/                                 one test file per file above
app/test/app/demo_boundary_test.dart           new: the real app never imports the demo
tools/demo/build.sh  check.js  images.js       new: build, browser check, favicon and link preview
.github/workflows/demo.yml                     new
docs/images/                                   new: three pictures for the README
```

---

### Task 1: The shared screens in the demo

**Files:** create `app/lib/app/demo_mode.dart`, `app/test/app/demo_mode_test.dart`,
`app/test/app/demo_boundary_test.dart`; modify the four files marked above and `app/test/helpers/app_harness.dart`.

**Interfaces — produces:**

```dart
/// What the portfolio demo changes in the shared screens.
class DemoMode {
  const DemoMode({required this.samples, required this.openSource});
  final List<DemoSample> samples;
  /// Opens the code on GitHub.
  final VoidCallback openSource;
}

/// A receipt or proof that can be opened instead of taking a photo.
class DemoSample {
  const DemoSample({required this.title, required this.subtitle, required this.photo});
  final String title;
  final String subtitle;
  final Uint8List photo;
}

/// Null in the real app.
final demoModeProvider = Provider<DemoMode?>((ref) => null);
```

`pumpApp` gets `DemoMode? demo` (overrides `demoModeProvider`).

- [ ] **Step 1: Write the failing tests** in `demo_mode_test.dart`. `demo` has three samples (title "Struk minimarket",
  "Bukti transfer BCA", "Bukti QRIS", any small valid PNG) and counts `openSource` calls in `opened`.

```dart
const closing = 'Semua data di sini karangan. Muat ulang halaman untuk '
    'mengembalikannya seperti awal.';
const explanation = 'Di demo ini hasil bacanya sudah disiapkan. Di aplikasi '
    'Android, foto struk atau bukti dibaca oleh AI.';

testWidgets('Beranda in the demo says so and links to the code', ...);
  // 'Demo, data contoh' above the total balance (compare dy); tap 'Lihat kode di GitHub' -> opened == 1
  // closing findsOneWidget; textContaining('Masuk sebagai') findsNothing
testWidgets('the account menu in the demo, also on an iPhone', ...);
  // debugDefaultTargetPlatformOverride = TargetPlatform.iOS
  // menu: 'Ekspor CSV', 'Lihat kode di GitHub'; 'Keluar' findsNothing; tapping the link -> opened == 1
testWidgets('Scan in the demo offers the three samples', ...);
  // the three titles, explanation; 'Foto struk atau bukti', 'Pilih dari galeri' findsNothing
testWidgets('a sample opens like a photo, with its own words', ...);
  // scans.hold = Completer(); tap 'Struk minimarket'; pump
  // 'Membuka hasil contoh…' findsOneWidget, 'Membaca foto…' findsNothing
  // identical(scans.lastPhoto, demo.samples.first.photo); complete -> 'Periksa struk' findsOneWidget
testWidgets('the month strip can be dragged with the mouse in the demo only', ...);
  // MaterialApp.scrollBehavior!.dragDevices contains PointerDeviceKind.mouse; without demo: scrollBehavior isNull
testWidgets('200% text on 320 dp overflows nowhere', ...);
  // Beranda and Scan, textScaleFactorTestValue = 2, size Size(320, 640); tester.takeException() isNull
testWidgets('the real app shows nothing of it', ...);
  // without demo: 'Demo, data contoh', 'Lihat kode di GitHub' findsNothing; 'Keluar' in the menu;
  // 'Masuk sebagai pemilik@contoh.id'; both photo buttons on Scan
```

  `demo_boundary_test.dart`: every `.dart` file under `lib/` outside `lib/demo/` and `lib/main_demo.dart` has no
  `import` or `export` line containing `demo/`; `lib/main.dart` contains no `demo`.

- [ ] **Step 2: Run them.** `cd app && flutter test test/app/demo_mode_test.dart test/app/demo_boundary_test.dart`
  Expected: compile error, `demo_mode.dart` does not exist.

- [ ] **Step 3: Implement.**
  - Beranda: first child of the list, a `Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: center)` with a pill
    (`colors.well`, `StadiumBorder`, `AppTypography.caption`, `colors.ink`) and a `TextButton` styled like "Kelola",
    then `SizedBox(height: 12)`. The last line shows `closing` instead of "Masuk sebagai …".
  - Account menu: "Ekspor CSV" when the platform is Android **or** `demo != null`; then "Lihat kode di GitHub" in the
    demo and "Keluar" otherwise.
  - Scan: `_Choosing()` shows `_ChooseSample(samples: demo.samples, onOpen: _read)`: a `GroupedSection` with one row per
    sample (thumbnail 44 × 56, `BoxFit.cover`, `Alignment.topCenter`, radius 6, excluded from semantics; title
    `AppTypography.body`; subtitle `AppTypography.caption`, `colors.ink2`; chevron), then `explanation` styled like the
    note under the photo buttons. `_ReadingPhoto` gets a `label`.
  - `app.dart`: `scrollBehavior: demo == null ? null : const MaterialScrollBehavior().copyWith(dragDevices:
    PointerDeviceKind.values.toSet())`.

- [ ] **Step 4: Run the new tests, then everything:** `flutter analyze` and `flutter test`.
  Expected: "No issues found!"; the 958 existing tests and the new ones pass.

- [ ] **Step 5: Commit** — `Demo: the shared screens can say they are a demo`

---

### Task 2: Demo storage for wallets, transactions and reports

**Files:** create `demo_store.dart`, `demo_wallets.dart`, `demo_transactions.dart`, `demo_reports.dart` and
`app/test/demo/demo_wallets_test.dart`, `demo_transactions_test.dart`.

**Interfaces — produces:**

```dart
/// Everything the demo knows, in memory only. All its repositories share one.
class DemoStore {
  DemoStore({
    Iterable<Wallet> wallets = const [],
    Iterable<Category> categories = const [],
    Iterable<Transaction> transactions = const [],
    Iterable<Budget> budgets = const [],
    this.adminFeeCategoryId,
  });

  /// By id. The `balance` in here is not used: see [walletsWithBalance].
  final Map<String, Wallet> wallets;
  final Map<String, Category> categories;
  /// By id, in the order they were recorded.
  final Map<String, Transaction> transactions;
  final Map<(String categoryId, DateTime month), Budget> budgets;
  /// The category of the last admin fee.
  String? adminFeeCategoryId;

  List<Wallet> walletsWithBalance();
}

/// Refuses like the database does: throws the app's failure for [code].
Never breakRule(String code) =>
    throw AppFailure.from(PostgrestException(message: '', code: code));

class DemoWalletRepository implements WalletRepository { DemoWalletRepository(DemoStore store); }
class DemoTransactionRepository implements TransactionRepository { DemoTransactionRepository(DemoStore store); }
class DemoReportRepository implements ReportRepository { DemoReportRepository(DemoStore store); }
```

- [ ] **Step 1: Write the failing tests.** Stores are built from `test/helpers/fixtures.dart`. `fails(code)` is a
  matcher in `test/demo/fails.dart`: `throwsA(isA<AppFailure>().having((f) => f.code, 'code', code))`.
  Every test of a refusal also checks that nothing changed.

```dart
// demo_wallets_test.dart
test('the balance is the opening balance and everything since its date', ...);
  // opening 100000 at 1 Dec 08:00; expense 30000 at 07:59 (ignored), 25000 at 08:00, income 50000 -> 125000
test('a transfer counts per wallet, each from its own opening date', ...);
  // from opens 1 Dec, to opens 10 Dec, transfer 40000 on 5 Dec -> from -40000, to unchanged
test('the first wallet becomes primary, the next one does not', ...);
test('setPrimary moves the star; exactly one primary is left', ...);
test('setPrimary: archived DS102, unknown P0002', ...);
test('the primary wallet is not archived or deleted: DS102', ...);
test('a wallet in use is not deleted: 23503', ...);      // as walletId and as toWalletId
test('an archived wallet stays in the list, and comes back', ...);
test('update changes name, kind and opening balance', ...);  // name trimmed, date cut to the minute

// demo_transactions_test.dart
test('listBetween: from is in, to is out; newest first, then last recorded first', ...);
test('listAll: oldest first, then by id', ...);
test('create stores lines, trimmed text and source manual', ...);  // '  ' -> null; sortOrder 0, 1
test('create again with the same id changes the transaction and adds none', ...);  // position in the list kept
test('create again with another type: DS304', ...);
test('no lines DS301, transfer with lines ignored, amount 0 DS303', ...);
test('an archived wallet or category cannot be newly chosen: DS101, DS202', ...);  // create and update
test('they may stay on a transaction that has them', ...);
test('a category of the other type: DS203', ...);
test('update keeps type, source and reference; an unknown id: P0002', ...);
test('deleting a transfer deletes its admin fee', ...);
test('expensesByCategory adds up lines per month and category, expenses only', ...);
  // two months; a transfer and an income are not in it; a month without expenses has no rows
```

- [ ] **Step 2: Run them.** `flutter test test/demo` — Expected: compile error.
- [ ] **Step 3: Implement.** Check every rule before changing anything, so a refusal leaves the store as it was. New
  ids: `const Uuid().v4()`. Lists handed out are new lists. All methods are `async`, so a refusal is a failed future.
- [ ] **Step 4: Run them, and `flutter analyze`.** Expected: all pass, "No issues found!".
- [ ] **Step 5: Commit** — `Demo: wallets, transactions and reports in memory, with the database's rules`

---

### Task 3: Demo storage for categories and budgets

**Files:** create `demo_categories.dart`, `demo_budgets.dart` and their tests.

**Interfaces — consumes:** `DemoStore`, `breakRule`, `fails`. **Produces:** `DemoCategoryRepository(DemoStore)`,
`DemoBudgetRepository(DemoStore)`.

- [ ] **Step 1: Write the failing tests.**

```dart
// demo_categories_test.dart
test('createMany keeps given ids, so a sub finds its parent', ...);
test('update keeps type and archived; reorder changes sortOrder only', ...);
test('the last active expense category is not archived or deleted: DS201', ...);
test('archiving a parent archives its subs', ...);
test('and changes nothing when that would archive the last one: DS201', ...);
  // the only active expense categories are the parent and its sub
test('restoring a parent leaves its subs archived', ...);
test('an active sub cannot be under an archived parent: DS204', ...);  // restore, create and update
test('a category with lines, a budget or subs is not deleted: 23503', ...);
test('deleting the category of the last admin fee forgets it', ...);   // adminFeeCategoryId isNull

// demo_budgets_test.dart
test('listFor returns the asked months only', ...);
test('save adds, and changes the one that is there', ...);
test('only expense parents: a sub or an income category DS501', ...);
test('an archived category: no new budget DS502, but its own may change', ...);
test('addMissing adds what is missing and never changes a budget', ...);
test('addMissing adds nothing when one of them is refused', ...);
test('delete removes one month only', ...);
```

- [ ] **Step 2: Run them.** Expected: compile error.
- [ ] **Step 3: Implement** both repositories.
- [ ] **Step 4: Run `flutter test test/demo` and `flutter analyze`.** Expected: all pass.
- [ ] **Step 5: Commit** — `Demo: categories and budgets in memory`

---

### Task 4: The prepared scans

**Files:** create `prepared_scans.dart`, `sample_photo.dart`, `demo_scans.dart` and their tests.

**Interfaces — consumes:** `DemoStore`, `DemoTransactionRepository`, `breakRule`. **Produces:**

```dart
class PreparedScan {
  const PreparedScan({required this.title, required this.subtitle, required this.scan});
  final String title;
  final String subtitle;
  final ScanResult scan;
}

/// The three samples. All of today, and never in the future.
List<PreparedScan> preparedScans(DateTime now);

/// What a picture says, row by row.
typedef SampleRow = ({String left, String right, bool strong});
List<SampleRow> sampleRows(ScanResult scan);

/// A PNG, 720 wide.
Future<Uint8List> drawSample(ScanResult scan);

class DemoScanRepository implements ScanRepository {
  /// [prepared] are the photos the visitor can open; [delay] is how long reading seems to take.
  DemoScanRepository(DemoStore store, {
    required Map<Uint8List, ScanResult> prepared,
    Duration delay = const Duration(seconds: 1),
  });
}
```

The three samples (`now` cut to the minute, minus the minutes given, but not before today 00:00):

| Title · subtitle | Reading |
| --- | --- |
| Struk minimarket · Empat barang dan pajak | receipt, "Swalayan Contoh", 40 minutes ago. Beras 5 kg 1 × 78.500; Minyak goreng 2 L 1 × 38.900; Sabun cuci piring 2 × 14.500 = 29.000; Sampo 1 × 32.000; tax 19.624; total 198.024 |
| Bukti transfer BCA · Dengan biaya admin | bcaTransfer, "Budi Santoso", 20 minutes ago. Bank Contoh ••••1234, note "Bayar arisan", status "Berhasil", total 275.000, fee 2.500, reference CONTOH0001 |
| Bukti QRIS · Bayar di kedai | qrisPayment, "Kedai Contoh", 5 minutes ago. total 35.000, reference CONTOH0002 |

- [ ] **Step 1: Write the failing tests.**

```dart
// prepared_scans_test.dart
test('the receipt adds up', ...);           // items + tax == total == 198024; ReceiptDraft.fromScan(...).difference == 0
test('nothing is in the future or before today', ...);   // now 14:05:30, and 00:03 on 1 Jan
test('every picture says CONTOH and what is read from it', ...);
  // sampleRows: first row left 'CONTOH'; receipt: every item name, 'Rp198.024', 'Pajak';
  // BCA: 'Budi Santoso', '••••1234', 'Rp275.000', 'Rp2.500', 'CONTOH0001'; QRIS: 'Kedai Contoh', 'Rp35.000'
test('a picture is a PNG, 720 wide', ...);  // decoded; pixel (2, 2) white; not a single colour

// demo_scans_test.dart  (delay: Duration.zero)
test('reading gives the result that belongs to the photo, with a new extraction id', ...);
test('cancelling ends the wait', ...);      // delay 1 minute, cancel completes -> the future ends
test('a receipt is saved with source receipt; its lines add up to the total', ...);
test('a receipt whose lines do not add up: DS301', ...);
test('a proof is saved with its source, reference and fee', ...);
  // fee: own expense, relatedTransactionId == id, 'Biaya admin transfer', same source; adminFeeCategory() == its category
test('saving a proof again with the same id replaces it and its fee', ...);  // expense -> transfer
test('a reference of another transaction: 23505, and nothing changes', ...);  // 'CONTOH 0001' equals 'CONTOH0001'
test('a refused proof leaves the earlier one', ...);   // same id, now an archived category: DS202
test('opened again: a proof is recorded, a receipt is a possible duplicate', ...);
  // {ALREADY_RECORDED}, {POSSIBLE_DUPLICATE}; proof saved with another total -> {POSSIBLE_DUPLICATE}
test('a deleted proof can be saved again', ...);       // warnings isEmpty, save succeeds
test('the fee category is forgotten with its category', ...);
  // category deleted -> adminFeeCategory() isNull; archived -> ProofDraft.fromScan(...).feeCategoryId isNull
```

- [ ] **Step 2: Run them.** Expected: compile error.
- [ ] **Step 3: Implement.**
  - The photo is found with `identical`, not by comparing bytes.
  - Warnings as in `validate.ts`: same reference **and** total → `ALREADY_RECORDED`; else same reference, or an expense
    or transfer with the same total at most 5 minutes away → `POSSIBLE_DUPLICATE`.
  - Save through `toTransaction()` and `toFeeTransaction()` of the drafts and the rules of `DemoTransactionRepository`,
    then set `source` (`receipt`, `bca_transfer`, `qris`), `referenceNo` without spaces, and `relatedTransactionId`.
  - `saveProof` puts the earlier transaction and fee back when a rule refuses.
  - Picture: white, black Plus Jakarta Sans, "CONTOH" large at the top, rows left and right, thin grey lines between
    parts, height as needed. One plain layout for all three, so it looks like no real bank or shop.
- [ ] **Step 4: Run `flutter test test/demo` and `flutter analyze`.** Expected: all pass.
- [ ] **Step 5: Commit** — `Demo: three prepared scans, drawn with today's date`

---

### Task 5: The invented data

**Files:** create `demo_seed.dart`, `app/test/demo/demo_seed_test.dart`.

**Interfaces — produces:** `DemoStore demoSeed(DateTime now)`.

Wallets, opened at 00:00 on the 1st of the month five months ago: BCA (bank, primary) 1.850.000; GoPay (ewallet) 120.000;
Tunai (cash) 150.000. Categories: all of `kCategoryTemplates`, subs under their parent. `adminFeeCategoryId`: Lain-lain.

Transactions, for each of the six months. Six numbers are the six months, oldest first, in thousands of rupiah; one
number is every month; `0` means none that month.

| Day, time | Wallet | Name | Category: amount |
| --- | --- | --- | --- |
| 1, 08.00 | BCA | Gaji bulanan | Gaji: 5500 |
| 2, 09.00 | BCA | Kos | Tagihan: 1500 |
| 2, 17.30 | BCA → Tunai | note "Tarik tunai" | transfer 250 |
| 3, 10.00 | BCA → GoPay | note "Isi saldo" | transfer 250, fee 1 in Lain-lain, source `bca_transfer`, reference `CONTOH` + `yyyyMM` |
| 4, 08.00 | BCA | Internet rumah | Internet & pulsa: 350 |
| 4, 12.30 | GoPay | Warung Bu Tini | Makan di luar: 32, 28, 35, 30, 41, 33 |
| 5, 19.10 | BCA | Token listrik | Listrik: 302, 352, 302, 402, 352, 302 |
| 6, 10.15 | BCA | Swalayan Contoh | Belanja dapur: 286.5, 312.4, 268.9, 341.2, 298.7, 305.3 · Kebutuhan rumah: 96, 84.5, 112, 78.9, 131.5, 89 · Perawatan diri: 45, 0, 62.5, 38, 54, 47.5 |
| 7, 08.05 | GoPay | Ojek online | Ojol & taksi: 24, 31.5, 18, 27.5, 22, 26 |
| 8, 16.00 | Tunai | Jajan sore | Jajan & kopi: 18, 24, 15, 28, 21, 19 |
| 9, 07.40 | BCA | Isi bensin | Bensin: 150, 150, 200, 150, 200, 150 |
| 10, 09.20 | BCA | Air bulanan | Air: 84.2, 91.6, 79.8, 88.4, 93.1, 86.7 |
| 11, 19.30 | GoPay | Nonton bioskop | Hiburan: 0, 110, 0, 95, 120, 85 |
| 12, 06.45 | Tunai | Pasar pagi | Belanja dapur: 87, 64.5, 92, 71, 83.5, 78 |
| 13, 19.00 | BCA | Makan malam keluarga | Makan di luar: 245, 0, 318, 186, 274, 228 |
| 14, 18.20 | GoPay | Ojek online | Ojol & taksi: 36, 29, 42.5, 33, 38.5, 31 |
| 15, 15.00 | BCA | Toko Baju Contoh | Pakaian: 0, 329, 0, 0, 459, 0 |
| 16, 11.00 | Tunai | Parkir dan tol | Parkir & tol: 15, 25, 10, 35, 20, 15 |
| 17, 20.00 | BCA | Langganan film | Hiburan: 59 |
| 18, 13.15 | BCA | Apotek | Kesehatan: 0, 126.5, 0, 214, 0, 98 |
| 19, 15.45 | GoPay | Kedai Kopi Contoh | Jajan & kopi: 38, 42, 29, 45, 36, 34 |
| 20, 10.30 | BCA | Swalayan Contoh | Belanja dapur: 198.6, 224.3, 176.9, 251.8, 207.4, 215.2 |
| 21, 12.10 | Tunai | Warung Bu Tini | Makan di luar: 52, 47, 61, 44, 58, 49 |
| 22, 09.00 | BCA | Kursus online | Pendidikan: 0, 0, 349, 0, 0, 199 |
| 23, 07.50 | BCA | Isi bensin | Bensin: 150, 200, 150, 150, 200, 150 |
| 24, 21.00 | GoPay | Ojek online | Ojol & taksi: 21, 26.5, 33, 19.5, 28, 24.5 |
| 25, 09.00 | BCA | Bonus proyek | Bonus (income): 0, 0, 1250, 0, 0, 0 |
| 26, 18.45 | BCA | Makan bersama teman | Makan di luar: 164, 211, 0, 238, 152, 187 |
| 27, 14.00 | Tunai | Iuran RT | Lain-lain: 50, 0, 75, 50, 0, 50 |
| 28, 10.00 | BCA | Swalayan Contoh | Belanja dapur: 142.3, 118.7, 166.4, 129.9, 154.6, 138.2 |

Every day also today: 07.30 Kedai Kopi Contoh, GoPay, Jajan & kopi 23; 12.20 Warung Bu Tini, Tunai, Makan di luar 27.
What is planned after today is left out. What is planned later today happens now (`now` cut to the minute).

Budgets: last month Makan & Minum 1.500.000, Transportasi 600.000, Belanja 500.000, Tagihan 2.400.000, Hiburan 200.000.
This month Makan & Minum 1.400.000, the next three the same, Hiburan none.

- [ ] **Step 1: Write the failing tests.** The promises are one function `expectPromises(DateTime now)`, run for: 1 Dec
  2026 00:05, 15 Dec 2026 12:00, 31 Dec 2026 23:59, 1 Jan 2027 09:00, 31 Jan 2027 09:00, 29 Feb 2028 12:00, 1 Mar 2028
  12:00, and once for every day of 2028 at noon.

```dart
void expectPromises(DateTime now);
  // no occurredAt after now; the oldest month is addMonths(monthOf(now), -5)
  // walletsWithBalance(): three, BCA primary, every balance > 0
  // a salary on the 1st of each of the six months
  // at least two expenses with dayOf(occurredAt) == dayOf(now)
  // one expense with three lines; one transfer with a fee related to it
  // last month: exactly one of the five budgets is exceeded (MonthReport), and it is Belanja
  // this month: four budgets; report.copyable has exactly Hiburan
  // preparedScans(now) read on this store: no warnings, so no sample is taken for a duplicate
  // every transaction passes the rules: recreating the store by DemoTransactionRepository.create gives the same totals

test('26 December 2026: the numbers of the plan', ...);   // now 20:00
  // BCA 8488700, GoPay 252500, Tunai 416000
  // expenses per month: [4146600, 4537500, 4506000, 4656200, 4954300, 4412200]
test('right after midnight on the first', ...);           // 1 Jan 2027 00:05: salary and both of today at 00:05
test('the same day gives the same data', ...);            // ids included
test('all template categories are there', ...);           // names, parents, icons, colours, sort order
```

- [ ] **Step 2: Run them.** Expected: compile error.
- [ ] **Step 3: Implement** the table as a constant list and one loop. Ids are fixed texts such as `demo-2026-12-06-0`.
- [ ] **Step 4: Run `flutter test test/demo` and `flutter analyze`.** Expected: all pass. The numbers were checked with
  a separate calculation for every day of 2026–2028; if one differs, look for the mistake, do not change the number.
- [ ] **Step 5: Commit** — `Demo: six months of invented data that follow today`

---

### Task 6: The page itself

**Files:** create `demo_app.dart`, `browser.dart`, `main_demo.dart`, `app/web/*`, `tools/demo/*`,
`app/test/demo/demo_app_test.dart`, `app/test/app/demo_page_test.dart`; modify `app/pubspec.yaml` (`web: ^1.1.1`).

**Interfaces — produces:**

```dart
/// The whole app on invented data.
Future<Widget> buildDemoApp({
  required DateTime Function() clock,
  required FileSaver files,
  required VoidCallback openSource,
  Duration scanDelay = const Duration(seconds: 1),
});
```

`DemoAuthRepository`: always signed in, `currentUserId` "demo", `currentEmail` null, `changes` empty, `signInWithGoogle`
returns true, `signOut` does nothing. `DemoSharedPhotoSource`: an empty stream. `ProviderScope` with
`retry: (_, _) => null`, like `main.dart`.

- [ ] **Step 1: Write the failing tests.** `demo_app_test.dart` (build the app inside `tester.runAsync`, clock 26 Dec
  2026 20:00, `scanDelay` zero, `FakeFileSaver`):

```dart
testWidgets('opens on Beranda with the data of the plan', ...);     // Rp9.157.200, Rp4.412.200
testWidgets('Beranda, Riwayat and Laporan agree on this month', ...);  // before and after adding an expense
testWidgets('the receipt sample is checked, saved and in Riwayat', ...);
  // 'Kategori untuk semua barang' -> 'Belanja dapur' -> Simpan; 'Swalayan Contoh' Rp198.024 in Riwayat
testWidgets('the BCA sample: Lain-lain is the fee category; opened again it is recorded', ...);
testWidgets('Salin dari bulan lalu adds the budget of Hiburan', ...);
testWidgets('Ekspor CSV hands over danasense-2026-12-26.csv with every transaction', ...);
```

  `demo_page_test.dart` reads `web/index.html`: contains `<base href="$FLUTTER_BASE_HREF">`, `lang="id"`, the title
  `DanaSense`, `Memuat DanaSense…`, `Belum terbuka? Coba muat ulang halaman.`, `og:title`, `og:description`,
  `og:image` with `https://keyun-github.github.io/danasense/og.png`, and exactly this lock:

```
default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' blob: data:; font-src 'self' data:; connect-src 'self' data: blob:; worker-src 'self' blob:; base-uri 'self'; form-action 'none'
```

- [ ] **Step 2: Run them.** Expected: compile error, and no `web/index.html`.
- [ ] **Step 3: Implement the app.** `browser.dart`: `BrowserFileSaver.save` makes a `Blob` (`text/csv;charset=utf-8`),
  clicks an `<a download>` and returns true; any error becomes `AppFailure('CSV gagal disimpan. Coba lagi.')`.
  `openSourcePage()` opens `https://github.com/Keyun-github/danasense` with `_blank` and `noopener`. `main_demo.dart`
  does what `main.dart` does before `runApp`, without `SystemChrome`, the config, Supabase and Google.
- [ ] **Step 4: Implement the page.** The wallet drawing of `ic_launcher_foreground.xml` as inline SVG on a black
  rounded tile, 96 px, centred, text below. Light `#F2F2F4` / `#66666B`, dark `#000000` / `#A1A1A6`
  (`prefers-color-scheme`). `splash.js` removes the splash on `flutter-first-frame` and shows the hint after 20 s.
  Description: "Aplikasi keuangan pribadi: catat pengeluaran, scan struk, atur budget. Coba demonya di browser."
  `tools/demo/images.js` renders `favicon.png` (64 × 64) and `og.png` (1200 × 630: icon, name, the description, and
  Beranda from the demo).
- [ ] **Step 5: `tools/demo/build.sh`**, used by people and by GitHub:

```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../app"
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run \
  --base-href /danasense/ -t lib/main_demo.dart
```

- [ ] **Step 6: `tools/demo/check.js <output folder>`**: serves `app/build/web` under `/danasense/` from the script
  itself, and runs these in parallel for 390 × 844 and 1280 × 800, light and dark. It finds buttons by role after
  switching on Flutter's semantics (click `flt-semantics-placeholder`). It fails on any page error, any console error
  other than the blocked Google script, and any request to another host.
  - `splash`: visible first, gone after the first frame; with `main.dart.js` held back and Playwright's clock moved 21 s,
    the hint shows.
  - `add`: an expense of 45.000; the month total on Beranda goes up by exactly that.
  - `scan`: all three samples are saved; the BCA one opened again says "Bukti ini sudah tercatat. Cek di Riwayat."
  - `csv`: the download is named `danasense-<today>.csv` and has one line per transaction and a header.
  - `back`: from Laporan, from Tambah, during "Membuka hasil contoh…" and from Periksa with a sheet open: Beranda.
  - `strip`: dragging the month strip with the mouse moves it.
  - `reload`: from Riwayat back to Beranda, with the first balance again.
  - Screenshots of Beranda, Laporan, Periksa struk and the samples at `deviceScaleFactor: 2`.
- [ ] **Step 7: Run everything.** `flutter analyze`; `flutter test`; `tools/demo/build.sh && NODE_PATH=$(npm root -g)
  node tools/demo/check.js <scratchpad>/demo`. Expected: all pass, the check ends with `OK` in about a minute. Look at
  every screenshot, light and dark.
- [ ] **Step 8: Check the page for what may not be in it.** In `app/build/web`: no `supabase.co`, no
  `apps.googleusercontent.com`, no `sb_publishable`, no `gmail.com`. Expected: no match.
- [ ] **Step 9: Commit** — `Demo: the app as a web page, with a splash and a check in a real browser`

---

### Task 7: Ready to go online, but not online

**Files:** create `.github/workflows/demo.yml`, `docs/images/{beranda,laporan,periksa-struk}.png`; modify `README.md`,
`CLAUDE.md`, `PLAN.md`, the spec.

- [ ] **Step 1: The workflow.** On push to `main` and by hand (`workflow_dispatch`). `permissions: contents: read`;
  `concurrency: demo-pages` without cancelling. Only GitHub's own actions, in the versions of the GitHub Pages
  documentation of 26 December 2026.

| Job | Steps |
| --- | --- |
| `test` | `actions/checkout@v6`; `git clone --depth 1 --branch 3.50.3 https://github.com/flutter/flutter.git`; `flutter pub get --enforce-lockfile`; `flutter analyze`; `flutter test` |
| `build` (needs `test`, only on `main`) | checkout, Flutter, `tools/demo/build.sh`, `actions/upload-pages-artifact@v4` with `path: app/build/web` |
| `deploy` (needs `build`) | `permissions: pages: write, id-token: write`; environment `github-pages` with the page URL; `actions/deploy-pages@v4` |

- [ ] **Step 2: Check the workflow.** Parse it as YAML, and run every `run:` line here in a fresh clone of the branch.
  Expected: all succeed. The two Pages actions cannot be tried here; say so to the user.
- [ ] **Step 3: README** as in spec §12: the English opening sentence, the demo link, three pictures side by side, then
  in Indonesian: Fitur, Teknologi, Struktur repo (with `tools/demo/` and `.github/workflows/`), Status by phase. In
  Status: scan accuracy has not been measured, and the Android release is not closed yet.
- [ ] **Step 4: Other documents.** `CLAUDE.md`: structure (`app/lib/demo/`, `demo_mode.dart`, `tools/demo/`, the
  workflow) and commands (build, check). `PLAN.md` Bagian 10: one line for the web demo; "mode layar lebar" stays
  postponed. Spec: the four choices of this plan, and status "dibangun, belum online".
- [ ] **Step 5: Everything once more:** `flutter analyze`, `flutter test`, build, browser check. Expected: all pass.
- [ ] **Step 6: Commit and push** the working branch and `development`, not `main`.
- [ ] **Step 7: Stop.** Send the user the pictures (phone and laptop, light and dark) and ask permission to go online.
  Only after a yes: `main` gets the work, the user sets **Settings → Pages → Source: GitHub Actions** once, the workflow
  runs, and the link is opened and checked on the user's phone and laptop (spec §14).
