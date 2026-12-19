# Fase 3 Bagian 2 — Onboarding, Dompet, Kategori, gate Scan — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A new user signs in, creates a first wallet, picks categories, and lands in an app shell
(Beranda · Riwayat · Kategori · Dompet) where wallets and categories can be managed and Scan is gated.

**Architecture:** One repository per feature over `supabase_flutter`, behind Riverpod providers;
`AsyncNotifier` controllers reload their list after every write. The router redirect is a pure function
of (user id, setup status, location); setup status is derived from the loaded wallets and categories, so
it updates by itself after a write. Every database rule already exists (Part 1, live on cloud); the app
only translates error codes to Indonesian.

**Tech Stack:** Flutter 3.50.3 / Dart 3.14.3, `material_ui`, `flutter_riverpod` 3, `go_router` 18
(`StatefulShellRoute`), `supabase_flutter` 2, `intl`, `freezed` 4 + `json_serializable` 6 + `build_runner`,
`uuid` 4; pgTAP for one database behavior test.

**Spec:** `docs/superpowers/specs/2026-12-19-fase-3-pencatatan-manual-design.md` (§2 items 1–4 and 9,
§7.2, §7.4, §8). Database contract: `PLAN.md` §6 "Aturan Fase 3".

## Global Constraints

- Money is `int` rupiah, never `double`. Shown as `Rp25.000` (`id_ID`, no decimals); negative `-Rp25.000`.
- All UI text in Bahasa Indonesia; code, identifiers and comments in English.
- Import Material only from `package:material_ui/material_ui.dart` (never `package:flutter/material.dart`).
- Every screen's content is at most 720 dp wide and horizontally centered (`ContentWidth`, Task 1).
- No migration in this part. If a database change turns out necessary, stop and ask the user (new
  migration file + permission to apply to cloud).
- Never write `wallets.is_primary`; the primary wallet changes only through RPC `set_primary_wallet`.
- Timestamps go to the database as UTC ISO-8601 ending in `Z`; `opening_balance_at` is device time
  truncated to the minute.
- Onboarding categories are written in one batch insert on "Lanjut"; ticking/unticking writes nothing.
- Database errors reach the user only as `AppFailure.message` (Indonesian), never raw exception text.
- Only the publishable key is used (already in `env/*.json`); no secret in code, tests or logs.
- Package versions: `freezed` 4.0.3, `freezed_annotation` 3.1.0, `json_serializable` 6.15.2,
  `json_annotation` 4.12.0, `build_runner` 2.17.2, `uuid` 4.7.0, `http` as already locked. If `pub get`
  forces other versions, use what resolves and report the difference (CLAUDE.md rule 7).
- Riverpod 3 retries failing providers automatically. Turn that off (`retry` returning `null`) in the
  `ProviderScope` of `main.dart` and of the test harness, so a failed load shows "Coba lagi" instead of
  retrying silently and leaving timers pending in tests. If the installed API differs, follow its docs
  and record a ruling.
- Flutter SDK 3.50.3 lives at `$HOME/flutter` in the container, never in the repo. Every `flutter`/`dart`
  command runs from `app/` after `export PATH="$HOME/flutter/bin:$PATH"`.
- Generated `*.freezed.dart` / `*.g.dart` files are committed (so `flutter run` works right after
  `pub get`) and excluded from analysis.
- Commit on `claude/zen-bohr-lcm299`; every commit message ends with the two trailer lines
  (`Co-Authored-By: …` and `Claude-Session: …`). Pushing happens in Final checks.

## Review Focus

1. No network or a failed first load: the app stays on the loading screen with the error and
   "Coba lagi", and never redirects to onboarding (the user would think their data is gone).
   → Task 3, `load failure shows retry, not onboarding`.
2. Sign out, then sign in: a setup status computed while signed out (or for another user) must not
   route to onboarding, even for a frame. → Task 3, `setup of another user counts as unknown`.
3. Double tap on Simpan / Lanjut / Tambah: exactly one write. → Task 4 `Simpan is disabled while saving`,
   Task 6 `Tambah writes once`, Task 7 `Lanjut writes once on double tap`.
4. Pasted text or a 20-digit number in a money field: digits only, at most 15, no overflow.
   → Task 1 formatter and parser tests.
5. "Per tanggal" in the future: rejected with a message and Simpan disabled.
   → Task 4 `future opening date is rejected`.

## File structure

```
app/lib/core/money.dart                       formatRupiah, parseRupiah, RupiahInputFormatter
app/lib/core/dates.dart                       truncateToMinute, formatDateTime, toDbTimestamp
app/lib/core/errors.dart                      AppFailure + Indonesian copy per error code
app/lib/core/widgets/content_width.dart       ContentWidth (max 720 dp, centered)
app/lib/app/router.dart                       Routes, appRedirect, routerProvider (modified)
app/lib/app/setup_status.dart                 SetupStatus, setupStatusProvider
app/lib/app/shell.dart                        AppShell (bottom NavigationBar)
app/lib/app/loading_screen.dart               LoadingScreen ("Memuat data…" / error + Coba lagi)
app/lib/features/home/home_screen.dart        Beranda (modified: ScanGate)
app/lib/features/home/scan_gate.dart          ScanGate (three states)
app/lib/features/transactions/presentation/riwayat_screen.dart   placeholder until Part 3
app/lib/features/wallets/domain/wallet.dart   WalletKind, Wallet, WalletDraft, sortedWallets
app/lib/features/wallets/data/…               WalletRepository, SupabaseWalletRepository
app/lib/features/wallets/application/wallets_controller.dart
app/lib/features/wallets/presentation/        DompetScreen, WalletForm, WalletFormScreen
app/lib/features/categories/domain/           category.dart, category_templates.dart,
                                              category_tree.dart, category_selection.dart
app/lib/features/categories/data/…            CategoryRepository, SupabaseCategoryRepository
app/lib/features/categories/application/categories_controller.dart
app/lib/features/categories/presentation/     category_style.dart, KategoriScreen, CategoryForm,
                                              CategoryFormScreen, CategorySelectionList, TemplateScreen
app/lib/features/onboarding/                  OnboardingWalletScreen, OnboardingCategoryScreen
app/test/helpers/                             fakes, fixtures, app_harness.dart (pumpApp)
supabase/tests/database/categories.test.sql   +1 case: parent and sub in one insert
```

---

### Task 1: Toolchain and core utilities

**Files:**
- Modify: `app/pubspec.yaml`, `app/pubspec.lock`, `app/analysis_options.yaml`
- Create: `app/lib/core/money.dart`, `app/lib/core/dates.dart`, `app/lib/core/errors.dart`,
  `app/lib/core/widgets/content_width.dart`
- Test: `app/test/core/money_test.dart`, `dates_test.dart`, `errors_test.dart`, `content_width_test.dart`

**Interfaces:**
- Produces:
  ```dart
  const int kMaxMoneyDigits = 15;
  String formatRupiah(int amount);            // 25000 -> 'Rp25.000', -25000 -> '-Rp25.000'
  int? parseRupiah(String text);              // digits only; null if no digit or > 15 digits
  class RupiahInputFormatter extends TextInputFormatter {}   // shows '25.000' (prefix 'Rp' is the field's)
  DateTime truncateToMinute(DateTime t);
  String formatDateTime(DateTime t);          // local, 'd MMM y, HH.mm' in id_ID
  String toDbTimestamp(DateTime t);           // t.toUtc().toIso8601String(), ends with 'Z'
  class AppFailure implements Exception {
    const AppFailure(this.message, {this.code});
    final String message; final String? code;
    bool get offersArchive;                   // code == '23503'
    factory AppFailure.from(Object error);
  }
  const double kMaxContentWidth = 720;
  class ContentWidth extends StatelessWidget { const ContentWidth({super.key, required this.child}); }
  ```

- [ ] **Step 1: Install Flutter in the container**

  Download `https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.3-stable.tar.xz`
  into the scratchpad, extract it into `$HOME` (gives `$HOME/flutter`), run
  `git config --global --add safe.directory "$HOME/flutter"` and `flutter config --no-analytics`.
  Run: `flutter --version` — Expected: `Flutter 3.50.3` … `Dart 3.14.3`.

- [ ] **Step 2: Baseline**

  Run: `flutter pub get && flutter analyze && flutter test`
  Expected: `No issues found!` and `+11: All tests passed!`

- [ ] **Step 3: Add dependencies**

  `flutter pub add freezed_annotation:^3.1.0 json_annotation:^4.12.0 uuid:^4.7.0 http`, then
  `flutter pub add dev:build_runner:^2.17.2 dev:freezed:^4.0.3 dev:json_serializable:^6.15.2`.
  In `analysis_options.yaml` add `lib/**/*.freezed.dart` and `lib/**/*.g.dart` to `analyzer.exclude`.
  Run: `flutter pub get` — Expected: `Got dependencies!`

- [ ] **Step 4: Write the failing tests**

  `money_test.dart`:
  - `formatRupiah`: `25000 → 'Rp25.000'`, `0 → 'Rp0'`, `1234567 → 'Rp1.234.567'`, `-25000 → '-Rp25.000'`.
  - `parseRupiah`: `'Rp25.000' → 25000`, `'25.000' → 25000`, `'' → null`, `'abc' → null`,
    `'9' * 15 → 999999999999999`, `'1' * 16 → null`.
  - `RupiahInputFormatter` (apply `formatEditUpdate(old, new)`): typing `'25000'` gives `'25.000'`;
    pasting `'Rp 1.250.000,-'` gives `'1.250.000'`; `'007'` gives `'7'`; `'0'` stays `'0'`; `''` stays `''`;
    a 16th digit returns the old value unchanged; the cursor is at the end of the result.

  `dates_test.dart` (`setUpAll(() => initializeDateFormatting('id_ID'))`):
  - `truncateToMinute(DateTime(2026, 12, 19, 14, 30, 45, 123)) == DateTime(2026, 12, 19, 14, 30)`.
  - `formatDateTime(DateTime(2026, 12, 19, 14, 5)) == '19 Des 2026, 14.05'`.
  - `toDbTimestamp(DateTime.utc(2026, 12, 19, 7, 30)) == '2026-12-19T07:30:00.000Z'`; for a local time
    the result ends with `'Z'` and `DateTime.parse(result) == t.toUtc()`.

  `errors_test.dart`, table-driven over the copy table in Step 6:
  - `AppFailure.from(PostgrestException(message: 'x', code: c)).message` equals the table's text for
    every code `c`, and `.code == c`.
  - `offersArchive` is true for `'23503'` only.
  - `http.ClientException('x')`, `SocketException('x')` and `TimeoutException('x')` give the network text.
  - code `'XX000'` and `StateError('x')` give the default text.
  - `AppFailure.from(someAppFailure)` returns the same instance.

  `content_width_test.dart`:
  - on a 1200×800 surface (`tester.view.physicalSize`, `devicePixelRatio = 1`), a `SizedBox.expand`
    child of `ContentWidth` measures 720 wide with its left edge at 240;
  - on 400×800 it measures 400 wide.

- [ ] **Step 5: Run to verify they fail**

  Run: `flutter test test/core` — Expected: FAIL (the `core/` files do not exist).

- [ ] **Step 6: Implement the four files**

  `formatRupiah` uses `NumberFormat` in `id_ID` with no decimals; the test decides the exact output
  (no space between `Rp` and digits). `ContentWidth` = top-aligned `Align` + `ConstrainedBox(maxWidth: 720)`.
  `AppFailure.from`: an `AppFailure` passes through; a `PostgrestException` maps by `code`; an
  `http.ClientException`, `SocketException` or `TimeoutException` maps to network; anything else maps to
  default. Copy table (exact text):

  | Code | Message |
  | --- | --- |
  | `DS101` | Dompet ini sudah diarsipkan. Pilih dompet lain atau pulihkan dulu. |
  | `DS102` | Dompet utama tidak bisa diarsipkan atau dihapus. Jadikan dompet lain sebagai utama dulu. |
  | `DS103` | Harus selalu ada satu dompet utama. Pilih lewat menu "Jadikan dompet utama". |
  | `DS201` | Kategori pengeluaran terakhir tidak bisa diarsipkan atau dihapus. Buat kategori pengeluaran lain dulu. |
  | `DS202` | Kategori ini sudah diarsipkan. Pilih kategori lain atau pulihkan dulu. |
  | `DS203` | Jenis kategori tidak cocok dengan jenis transaksi. |
  | `DS204` | Pulihkan kategori induknya dulu. |
  | `DS301` | Total transaksi harus sama dengan jumlah semua baris. |
  | `DS302` | Pindah dana tidak boleh punya baris kategori. |
  | `DS303` | Jumlah harus lebih dari Rp0. |
  | `DS304` | Jenis transaksi tidak bisa diubah. Hapus lalu catat ulang. |
  | `22023` | Data yang dikirim tidak lengkap. Periksa isian lalu coba lagi. |
  | `P0002` | Data tidak ditemukan. Mungkin sudah dihapus. |
  | `23503` | Data ini sudah dipakai, jadi tidak bisa dihapus. Arsipkan saja. |
  | `42501` | Kamu tidak punya akses ke data ini. Coba keluar lalu masuk lagi. |
  | `23505` | Data yang sama sudah ada. |
  | `22003` | Angka terlalu besar. |
  | `23514`, `23502`, `22P02` | Isian tidak valid. Periksa lalu coba lagi. |
  | network | Tidak ada koneksi internet. Coba lagi. |
  | default | Terjadi kesalahan. Coba lagi. |

- [ ] **Step 7: Run tests**

  Run: `flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`

- [ ] **Step 8: Commit** — `git add app/ && git commit` with message `App core: rupiah, dates, error copy, content width`.

### Task 2: Models, repositories, controllers

**Files:**
- Create: `app/lib/features/wallets/domain/wallet.dart`, `…/wallets/data/wallet_repository.dart`,
  `…/wallets/data/supabase_wallet_repository.dart`, `…/wallets/application/wallets_controller.dart`,
  `app/lib/features/categories/domain/category.dart`, `…/categories/data/category_repository.dart`,
  `…/categories/data/supabase_category_repository.dart`, `…/categories/application/categories_controller.dart`
  (plus their generated files)
- Create: `app/test/helpers/fake_wallet_repository.dart`, `fake_category_repository.dart`, `fixtures.dart`
- Modify: `app/lib/features/auth/data/auth_repository.dart`, `app/lib/main.dart`,
  `app/test/helpers/fake_auth_repository.dart`, `supabase/tests/database/categories.test.sql`
- Test: `app/test/features/wallets/wallet_model_test.dart`, `wallets_controller_test.dart`,
  `app/test/features/categories/category_model_test.dart`, `categories_controller_test.dart`

**Interfaces:**
- Consumes: `AppFailure`, `toDbTimestamp`, `truncateToMinute` (Task 1).
- Produces:
  ```dart
  // AuthRepository gains:
  String? get currentUserId;     // Supabase: currentUser?.id; fake: 'user-1' while signed in

  enum WalletKind { bank, ewallet, cash, other }   // .label: 'Bank', 'E-wallet', 'Tunai', 'Lainnya'
  @freezed Wallet { String id; String name; WalletKind kind; bool isPrimary; bool archived;
                    int openingBalance; DateTime openingBalanceAt; int balance; }
    // fromJson reads a v_wallet_balances row: wallet_id, name, kind, is_primary, archived,
    // opening_balance, opening_balance_at, balance
  @freezed WalletDraft { String name; WalletKind kind; int openingBalance; DateTime openingBalanceAt;
                         Map<String, Object?> toRow(); }
    // toRow: name (trimmed), kind (enum name), opening_balance,
    // opening_balance_at = toDbTimestamp(truncateToMinute(openingBalanceAt)); never is_primary
  List<Wallet> sortedWallets(Iterable<Wallet> wallets);   // primary first, then name, case-insensitive

  abstract class WalletRepository {
    Future<List<Wallet>> list();                  // every wallet, archived included
    Future<void> create(WalletDraft draft);
    Future<void> update(String id, WalletDraft draft);
    Future<void> setPrimary(String id);
    Future<void> setArchived(String id, bool archived);
    Future<void> delete(String id);
  }                                               // every method throws AppFailure only
  final walletRepositoryProvider = Provider<WalletRepository>(/* throws until overridden */);
  final walletsProvider = AsyncNotifierProvider<WalletsController, List<Wallet>>(…);
  class WalletsController extends AsyncNotifier<List<Wallet>> {
    // build: [] without calling the repository while currentUserId == null
    Future<void> create(WalletDraft d); Future<void> update(String id, WalletDraft d);
    Future<void> setPrimary(String id); Future<void> setArchived(String id, bool archived);
    Future<void> delete(String id);   // each: repository call, then reload state; rethrows AppFailure
  }

  enum CategoryType { expense, income }           // .label: 'Pengeluaran', 'Pemasukan'
  @freezed Category { String id; String? parentId; String name; CategoryType type; String? icon;
                      String? color; int sortOrder; bool archived; }   // fromJson: categories row
  @freezed CategoryDraft { String? id; String name; CategoryType type; String? parentId; String icon;
                           String color; int sortOrder;
                           Map<String, Object?> toInsertRow();  // id if set, parent_id (explicit null), name trimmed, type, icon, color, sort_order
                           Map<String, Object?> toUpdateRow(); } // exactly name, parent_id, icon, color, sort_order
  abstract class CategoryRepository {
    Future<List<Category>> list();                // every category, archived included
    Future<void> createMany(List<CategoryDraft> drafts);   // ONE insert request, rows in given order
    Future<void> update(String id, CategoryDraft draft);
    Future<void> reorder(Map<String, int> sortOrders);    // one update per entry
    Future<void> setArchived(String id, bool archived);
    Future<void> delete(String id);
  }
  final categoryRepositoryProvider = Provider<CategoryRepository>(/* throws until overridden */);
  final categoriesProvider = AsyncNotifierProvider<CategoriesController, List<Category>>(…);
  class CategoriesController extends AsyncNotifier<List<Category>> {
    Future<void> createMany(List<CategoryDraft> d); Future<void> update(String id, CategoryDraft d);
    Future<void> reorder(Map<String, int> sortOrders);
    Future<void> setArchived(String id, bool archived); Future<void> delete(String id);
  }
  ```
  Test helpers: `FakeWalletRepository({List<Wallet> initial = const []})` and
  `FakeCategoryRepository({List<Category> initial = const []})`, each with `List<String> calls`
  (e.g. `'create:BCA'`, `'setPrimary:w2'`, `'setArchived:w1:true'`, `'delete:c3'`, `'createMany:3'`,
  `'reorder'`), `AppFailure? failNext` (the next write throws it once),
  `AppFailure? listError` (`list()` throws while set) and `Completer<void>? hold` (writes wait on it).
  They also record `List<CategoryDraft> lastCreated`, `Map<String, int>? lastReorder` and `WalletDraft? lastDraft`.
  `FakeWalletRepository.create` gives ids `w1, w2…`, sets `isPrimary` when no active primary exists, and
  sets `balance = openingBalance`. `createMany` keeps `draft.id` or assigns `c1, c2…`.
  `fixtures.dart`: `testWallet({...})` and `testCategory({...})` with sensible defaults.

- [ ] **Step 1: pgTAP — parent and sub in one insert**

  The template batch relies on Postgres row-level BEFORE triggers seeing rows inserted earlier in the
  same statement. In `categories.test.sql`, as a signed-in user, add:
  `lives_ok` on `insert into public.categories (id, parent_id, name, type, sort_order) select … from
  jsonb_populate_recordset(null::public.categories, '[parent row, sub row]')` (fixed UUIDs, parent first,
  type `expense`), described `'one insert can create a parent and its sub (template batch)'`; then
  `is(count of rows with that parent_id, 1, …)`. Change `plan(22)` to `plan(24)`.
  Run: `supabase db reset && supabase test db` — Expected: `Files=6, Tests=178`, `Result: PASS`.
  (This is a check on existing behavior. If it fails, stop and report: the batch design in Task 5 depends on it.)

- [ ] **Step 2: Write the failing tests**

  `wallet_model_test.dart`:
  - `Wallet.fromJson({'wallet_id': 'w1', 'name': 'BCA', 'kind': 'ewallet', 'is_primary': true,
    'archived': false, 'opening_balance': 1500000, 'opening_balance_at': '2026-12-19T07:30:00+00:00',
    'balance': -25000})` has `kind == WalletKind.ewallet`,
    `openingBalanceAt == DateTime.utc(2026, 12, 19, 7, 30)` and `balance == -25000`.
  - `WalletDraft(name: '  BCA  ', kind: WalletKind.bank, openingBalance: 0,
    openingBalanceAt: DateTime(2026, 12, 19, 14, 30, 59)).toRow()` equals
    `{'name': 'BCA', 'kind': 'bank', 'opening_balance': 0,
    'opening_balance_at': toDbTimestamp(DateTime(2026, 12, 19, 14, 30))}`.
  - `sortedWallets` puts the primary first, then `'bca'`, `'GoPay'`, `'jago'` (case-insensitive).

  `category_model_test.dart`:
  - `Category.fromJson` maps `parent_id: null`, `sort_order: 3`, `icon: null`.
  - `toInsertRow()` contains `'id'` only when set, `'parent_id': null` for a top-level draft, `'type': 'expense'`
    and the trimmed name; `toUpdateRow().keys` equals `{'name', 'parent_id', 'icon', 'color', 'sort_order'}`.

  `wallets_controller_test.dart` (a `ProviderContainer` with the fakes, `retry` off):
  - signed out: state is `[]` and `calls` is empty.
  - `create` → `lastDraft` is the draft, and the reloaded state contains the new wallet.
  - `setArchived` with `failNext = AppFailure('…', code: 'DS102')` throws that failure, and the state
    still holds the previous list.
  - `setPrimary('w2')` logs `'setPrimary:w2'`.

  `categories_controller_test.dart`:
  - `createMany` of three drafts logs `'createMany:3'` once and keeps their order.
  - `reorder({'c1': 1, 'c2': 0})` sets `lastReorder` to that map; `update`, `setArchived` and `delete` pass through;
    `failNext` is rethrown.

- [ ] **Step 3: Run to verify they fail**

  Run: `flutter test test/features` — Expected: FAIL (the types do not exist yet).

- [ ] **Step 4: Implement models, repositories, controllers, fakes**

  Run `dart run build_runner build --delete-conflicting-outputs` after writing the freezed classes.
  The Supabase repositories wrap every error with `AppFailure.from` and call:
  - wallets list: `from('v_wallet_balances').select()`
  - wallets create/update/delete: `from('wallets').insert/update/delete`
  - primary: `rpc('set_primary_wallet', params: {'p_wallet_id': id})`
  - archive: `update({'archived': archived})`
  - categories list: `from('categories').select('id,parent_id,name,type,icon,color,sort_order,archived')`
  - `createMany`: a single `insert(List)`
  - `reorder`: sequential `update({'sort_order': v}).eq('id', k)`

  In `main.dart`, override both repository providers with the Supabase implementations
  (`Supabase.instance.client`) and turn Riverpod retry off.

- [ ] **Step 5: Run tests**

  Run: `flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`

- [ ] **Step 6: Commit** — message `App data layer: wallet and category models, repositories, controllers`.

### Task 3: Router, setup status, shell, Scan gate

**Files:**
- Create: `app/lib/app/setup_status.dart`, `app/lib/app/shell.dart`, `app/lib/app/loading_screen.dart`,
  `app/lib/features/home/scan_gate.dart`, `app/lib/features/transactions/presentation/riwayat_screen.dart`
- Create placeholders (each a `Scaffold` with the AppBar title shown and a `ContentWidth` body; later tasks
  replace them): `wallets/presentation/dompet_screen.dart` (`'Dompet'`), `wallet_form_screen.dart`
  (`'Dompet baru'` / `'Ubah dompet'`), `categories/presentation/kategori_screen.dart` (`'Kategori'`),
  `category_form_screen.dart` (`'Kategori baru'` / `'Ubah kategori'`), `template_screen.dart`
  (`'Tambah dari template'`), `onboarding/onboarding_wallet_screen.dart` (`'Buat dompet pertama'`),
  `onboarding/onboarding_category_screen.dart` (`'Pilih kategori'`). Both onboarding screens have a
  "Keluar" action (`Key('sign-out')`).
- Modify: `app/lib/app/router.dart`, `app/lib/features/home/home_screen.dart`,
  `app/lib/features/auth/presentation/sign_in_screen.dart` (wrap in `ContentWidth`), `app/test/app/router_test.dart`
- Create: `app/test/helpers/app_harness.dart`, `app/test/features/home/scan_gate_test.dart`

**Interfaces:**
- Consumes: `walletsProvider`, `categoriesProvider`, `AuthRepository.currentUserId` (Task 2);
  `ContentWidth`, `AppFailure` (Task 1).
- Produces:
  ```dart
  abstract final class Routes {
    static const home = '/', riwayat = '/riwayat', kategori = '/kategori', dompet = '/dompet',
      signIn = '/masuk', memuat = '/memuat', mulaiDompet = '/mulai/dompet', mulaiKategori = '/mulai/kategori',
      dompetBaru = '/dompet/baru', kategoriBaru = '/kategori/baru', kategoriTemplate = '/kategori/template';
    static String dompetUbah(String id) => '/dompet/$id';
    static String kategoriUbah(String id) => '/kategori/$id';
    static String kategoriBaruFor(CategoryType t) => '/kategori/baru?jenis=${t.name}';
  }
  String? appRedirect({required String? userId, required SetupStatus? setup, required String location});
  class SetupStatus { const SetupStatus({required this.userId, required this.hasActiveWallet,
    required this.hasActiveExpenseCategory}); final String? userId; final bool hasActiveWallet;
    final bool hasActiveExpenseCategory; bool get isComplete; }
  final setupStatusProvider = FutureProvider<SetupStatus>(…);   // derived from walletsProvider + categoriesProvider
  class ScanGate extends StatelessWidget { const ScanGate({super.key, required this.status}); final SetupStatus status; }
  Future<void> pumpApp(WidgetTester tester, {FakeAuthRepository? auth, FakeWalletRepository? wallets,
    FakeCategoryRepository? categories, Size size = const Size(400, 800)});   // test helper
  ```

`appRedirect` rules, in order:
1. `userId == null` → `/masuk` (stay if already there).
2. Use `setup` only if `setup.userId == userId`; otherwise treat it as unknown → `/memuat`.
3. No active wallet → `/mulai/dompet`.
4. No active expense category → `/mulai/kategori`.
5. Complete, and on `/masuk`, `/memuat` or either onboarding route → `/`.
6. Otherwise `null`.

Router:
- `StatefulShellRoute.indexedStack` with branches `/`, `/riwayat`, `/kategori`, `/dompet` inside `AppShell`
  (`NavigationBar`, labels Beranda, Riwayat, Kategori, Dompet; icons `home`, `receipt_long`, `category`,
  `account_balance_wallet`).
- Form routes are top-level routes on the root navigator, so they have no bottom bar. `/kategori/baru`
  and `/kategori/template` are declared before `/kategori/:id`.
- The refresh notifier fires on every auth change and on every `setupStatusProvider` change. On an auth
  change it first invalidates `walletsProvider` and `categoriesProvider`.
- The redirect passes `ref.read(setupStatusProvider).value` only while signed in.

`LoadingScreen` (`/memuat`):
- Loading: progress indicator + `'Memuat data…'`.
- Error: title `'Gagal memuat data'`, `AppFailure.from(error).message`, and two buttons. `'Coba lagi'`
  invalidates both list providers; `'Keluar'` signs out.

`ScanGate`:
- No active wallet (checked first): `FilledButton.icon` with `Icons.lock_outline` and `'Buat dompet dulu'`;
  it pushes `/dompet/baru`.
- Otherwise, no active expense category: `'Buat kategori dulu'` with the same icon; it goes to `/kategori`.
- Complete: `'Scan'` with `Icons.document_scanner`; it shows the SnackBar `'Segera hadir'`.

Beranda keeps `'Masuk sebagai …'` and Keluar and adds `ScanGate`. `RiwayatScreen` shows
`'Riwayat transaksi segera hadir.'`.

- [ ] **Step 1: Write the failing tests**

  `router_test.dart`, unit tests for `appRedirect`:
  - signed out: `/` → `/masuk`, `/masuk` → `null`, `/mulai/dompet` → `/masuk`.
  - signed in, `setup == null`: `/` → `/memuat`, `/memuat` → `null`, `/masuk` → `/memuat`.
  - `setup of another user counts as unknown`: userId `'u1'` with a complete status for `'u2'`: `/` → `/memuat`.
  - no wallet: `/` → `/mulai/dompet`, `/mulai/kategori` → `/mulai/dompet`, `/mulai/dompet` → `null`.
  - wallet, no expense category: `/` → `/mulai/kategori`, `/mulai/dompet` → `/mulai/kategori`.
  - complete: `/masuk`, `/memuat`, `/mulai/dompet`, `/mulai/kategori` → `/`; `/dompet` and `/kategori/abc` → `null`.

  `router_test.dart`, widget tests through `pumpApp`:
  - signed out → `'Masuk dengan Google'`.
  - signed in, no wallets → `'Buat dompet pertama'`.
  - wallet plus only an income category → `'Pilih kategori'`.
  - complete → `'Masuk sebagai pemilik@contoh.id'`, the four NavigationBar labels; tapping `'Dompet'`
    shows the AppBar `'Dompet'`.
  - `load failure shows retry, not onboarding`: `wallets.listError = AppFailure('Tidak ada koneksi internet. Coba lagi.')`
    shows `'Gagal memuat data'` and that text, and `'Buat dompet pertama'` is absent. After clearing
    `listError` and tapping `'Coba lagi'`, Beranda appears.
  - sign in from the sign-in screen with seeded data → Beranda; Keluar → sign-in screen.
  - Beranda, Riwayat, Kategori and Dompet each contain a `ContentWidth`.

  `scan_gate_test.dart` (a `MaterialApp.router` with stub routes `/dompet/baru` and `/kategori` showing stub text):
  - no wallet and no category → `'Buat dompet dulu'` with the lock icon; tapping it shows the `/dompet/baru` stub.
  - wallet, no category → `'Buat kategori dulu'`; tapping it shows the `/kategori` stub.
  - complete → `'Scan'`; tapping it shows `'Segera hadir'`.

- [ ] **Step 2: Run to verify they fail**

  Run: `flutter test test/app test/features/home` — Expected: FAIL (`appRedirect`, `ScanGate` and the routes are missing).

- [ ] **Step 3: Implement the router, setup status, shell, loading screen, gate, placeholders and harness**

  The harness wraps `DanaSenseApp` in a `ProviderScope` that overrides the three repository providers,
  with retry off. It calls `initializeDateFormatting('id_ID')`, sets the surface size and runs `pumpAndSettle`.

- [ ] **Step 4: Run tests**

  Run: `flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`

- [ ] **Step 5: Commit** — message `App shell: onboarding redirect, loading screen, Scan gate`.

### Task 4: Wallet screens

**Files:**
- Create: `app/lib/features/wallets/presentation/wallet_form.dart`
- Modify: `app/lib/features/wallets/presentation/dompet_screen.dart`, `wallet_form_screen.dart`
- Test: `app/test/features/wallets/wallet_form_test.dart`, `dompet_screen_test.dart`

**Interfaces:**
- Consumes: `walletsProvider` and its methods, `Wallet`, `WalletDraft`, `sortedWallets` (Task 2);
  `RupiahInputFormatter`, `parseRupiah`, `formatRupiah`, `formatDateTime`, `truncateToMinute`,
  `AppFailure` (Task 1); `Routes` (Task 3).
- Produces (also used by Task 7):
  ```dart
  class WalletForm extends StatefulWidget {
    const WalletForm({super.key, this.initial, required this.submitLabel, required this.onSubmit,
      this.pickDateTime, this.now});
    final Wallet? initial;
    final String submitLabel;
    final Future<void> Function(WalletDraft draft) onSubmit;   // may throw AppFailure
    final Future<DateTime?> Function(BuildContext context, DateTime initial)? pickDateTime; // default: date then time picker
    final DateTime Function()? now;                            // clock, for tests
  }
  class WalletFormScreen extends ConsumerWidget { const WalletFormScreen({super.key, this.walletId}); final String? walletId; }
  ```

`WalletForm` fields (copy is exact):
- `'Nama dompet'`, hint `'mis. BCA, GoPay, Dompet tunai'`, maxLength 40; error `'Nama wajib diisi'` when the
  trimmed name is empty.
- `'Jenis'`: a `SegmentedButton<WalletKind>` with the four labels, default Bank.
- Balance field: label `'Saldo saat ini'` when creating, `'Saldo awal'` when editing; `prefixText: 'Rp'`,
  numeric keyboard, `RupiahInputFormatter`; empty counts as 0.
- `'Per tanggal'`: default `truncateToMinute(now())`, shown with `formatDateTime`, tap opens `pickDateTime`.
  - The default picker uses `firstDate` 2000-01-01 and `lastDate` today.
  - Helper text (spec): `'Isi saldo yang kamu lihat di aplikasi bank/e-wallet saat ini. Transaksi sebelum waktu ini tidak mengubah saldo.'`
  - Error `'Waktu tidak boleh di masa depan.'` when the value is after `now()`.
- The submit `FilledButton(submitLabel)` is disabled while the form is invalid or a submit is running.
  A thrown `AppFailure` shows its message (`Key('wallet-form-error')`) and re-enables the button.

`DompetScreen`:
- AppBar `'Dompet'`; `FloatingActionButton.extended` `'Dompet baru'` pushes `/dompet/baru`.
- Active wallets in `sortedWallets` order. Each tile shows:
  - a leading icon by kind (`account_balance`, `account_balance_wallet`, `payments`, `savings`);
  - the name, plus `Icons.star` (`Key('primary-star-<id>')`, tooltip `'Dompet utama'`) on the primary;
  - the kind label as subtitle;
  - `formatRupiah(balance)` and a menu as trailing.
- Tapping a tile pushes `Routes.dompetUbah(id)`.
- Menu items:
  - active wallet: `'Jadikan dompet utama'` (not on the primary), `'Arsipkan'`, `'Hapus'`;
  - archived wallet: `'Pulihkan'`, `'Hapus'`.
- A collapsed `ExpansionTile` `'Diarsipkan (n)'` (only when n > 0) lists archived wallets with their balance.
- Hapus:
  - First a confirm dialog `'Hapus dompet?'` / `'Dompet "<nama>" akan dihapus.'` / `'Batal'`, `'Hapus'`.
  - If that fails with `offersArchive`, a dialog `'Tidak bisa dihapus'` /
    `'Dompet ini sudah dipakai transaksi. Arsipkan saja?'` / `'Batal'`, `'Arsipkan'`.
  - Any other failure shows a SnackBar with its message.
- `WalletFormScreen`: AppBar `'Dompet baru'` / `'Ubah dompet'`; `WalletForm(submitLabel: 'Simpan')` calls
  `create`/`update`, then pops. An unknown id shows `'Dompet tidak ditemukan.'`.

- [ ] **Step 1: Write the failing tests**

  `wallet_form_test.dart` (standalone `WalletForm` inside a `MaterialApp`, fixed `now`):
  - Simpan is disabled with an empty name. After typing spaces, `'Nama wajib diisi'` shows and Simpan stays disabled.
  - `future opening date is rejected`: `pickDateTime` returns `now + 1 hour`; `'Waktu tidak boleh di masa depan.'`
    shows and Simpan is disabled.
  - `Simpan is disabled while saving`: `onSubmit` waits on a `Completer`; two taps → `onSubmit` called once.
  - Editing prefills the name, `'1.500.000'` and the formatted date. Submitting unchanged returns a draft with
    `openingBalanceAt == initial.openingBalanceAt` and `openingBalance == 1500000`.
  - `onSubmit` throwing `AppFailure('Pesan uji')` shows `'Pesan uji'` and Simpan is enabled again.

  `dompet_screen_test.dart` (`pumpApp` seeded with BCA primary 1.500.000, GoPay 50.000, archived `'Lama'`,
  and one expense category; open the Dompet tab):
  - Shows `'Rp1.500.000'` and `'Rp50.000'`; the star is only on BCA; `'Lama'` appears only after tapping `'Diarsipkan (1)'`.
  - `'Jadikan dompet utama'` on GoPay → `calls` contains `'setPrimary:<gopay id>'` and the star moves to GoPay.
  - `'Arsipkan'` on BCA with `failNext = AppFailure(<DS102 text>, code: 'DS102')` → a SnackBar shows the DS102 text.
  - `'Hapus'` on GoPay with `failNext` code `'23503'` → after confirming, the `'Dompet ini sudah dipakai transaksi. Arsipkan saja?'`
    dialog appears; tapping `'Arsipkan'` logs `'setArchived:<gopay id>:true'`.
  - `'Pulihkan'` on `'Lama'` logs `'setArchived:<lama id>:false'`.
  - `'Dompet baru'`, name `'Jago'`, balance typed `250000` (field shows `'250.000'`), Simpan → `lastDraft`
    has `openingBalance == 250000` and `kind == WalletKind.bank`; the list shows `'Jago'`.

- [ ] **Step 2: Run to verify they fail** — Run: `flutter test test/features/wallets` — Expected: FAIL.

- [ ] **Step 3: Implement `WalletForm`, `DompetScreen`, `WalletFormScreen`**

- [ ] **Step 4: Run tests** — Run: `flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`

- [ ] **Step 5: Commit** — message `Dompet: list, form, primary, archive, delete`.

### Task 5: Category domain: templates, style, tree, selection

**Files:**
- Create: `app/lib/features/categories/domain/category_templates.dart`, `category_tree.dart`,
  `category_selection.dart`, `app/lib/features/categories/presentation/category_style.dart`
- Test: `app/test/features/categories/category_templates_test.dart`, `category_tree_test.dart`,
  `category_selection_test.dart`

**Interfaces:**
- Consumes: `Category`, `CategoryDraft`, `CategoryType` (Task 2).
- Produces:
  ```dart
  class CategoryTemplate { const CategoryTemplate(this.name, this.type, this.icon, this.color,
    [this.children = const []]); final String name; final CategoryType type; final String icon;
    final String color; final List<CategoryTemplate> children; }
  const List<CategoryTemplate> kCategoryTemplates;   // D5, in the order below

  String normalizeName(String name);                 // trim, lowercase, collapse inner whitespace
  class CategoryRow { final Category category; final int depth; final bool isFirst; final bool isLast; }
  List<CategoryRow> activeTree(List<Category> all, CategoryType type);   // parents by (sortOrder, normalizeName), each followed by its active subs
  List<Category> archivedOf(List<Category> all, CategoryType type);      // by normalizeName
  int nextSortOrder(List<Category> all, {required CategoryType type, String? parentId}); // max sibling + 1 (archived count), else 0
  Map<String, int> reorderSiblings(List<Category> all, String id, int delta); // active siblings only; returns changed entries

  class SelectableCategory { final String key; final String name; final CategoryType type;
    final String? parentKey; final String? existingParentId; final String? existingParentName;
    final String icon; final String color; final bool checked; final bool custom; }
  class CategorySelection {
    const CategorySelection(this.nodes); final List<SelectableCategory> nodes;
    factory CategorySelection.fromTemplates(List<CategoryTemplate> templates);           // all unchecked
    factory CategorySelection.missingFrom(List<CategoryTemplate> templates, List<Category> existing);
    CategorySelection toggle(String key);  // checking a sub checks its parent; unchecking a parent unchecks its subs
    CategorySelection addCustom({required String name, required CategoryType type, String? parentKey,
      required String icon, required String color});                                     // added checked
    bool get hasChecked; bool get hasCheckedExpense;
    List<CategoryDraft> toDrafts({required List<Category> existing, required String Function() newId});
  }
  const String kDefaultCategoryIcon = 'category';
  const Map<String, IconData> kCategoryIcons;       // keys below
  const List<String> kCategoryColors;               // hex below, first = default
  IconData categoryIcon(String? key);               // unknown/null -> Icons.category
  Color categoryColor(String? hex, Color fallback);
  ```

Templates (icon key, color). Subs use their parent's color.
- **Pengeluaran:**
  - Makan & Minum (`restaurant`, `#FB8C00`): Makan di luar (`restaurant`), Jajan & kopi (`local_cafe`),
    Belanja dapur (`shopping_basket`)
  - Transportasi (`directions_car`, `#1E88E5`): Bensin (`local_gas_station`), Ojol & taksi (`two_wheeler`),
    Parkir & tol (`local_parking`)
  - Belanja (`shopping_bag`, `#D81B60`): Kebutuhan rumah (`home`), Pakaian (`checkroom`), Perawatan diri (`spa`)
  - Tagihan (`receipt_long`, `#5E35B1`): Listrik (`bolt`), Air (`water_drop`), Internet & pulsa (`wifi`)
  - Kesehatan (`local_hospital`, `#E53935`)
  - Hiburan (`movie`, `#8E24AA`)
  - Pendidikan (`school`, `#00897B`)
  - Lain-lain (`more_horiz`, `#546E7A`)
- **Pemasukan:** Gaji (`payments`, `#43A047`); Bonus (`card_giftcard`, `#7CB342`); Pemasukan lain (`savings`, `#6D4C41`).

Icon keys:
- The template keys above;
- plus `category`, `pets`, `sports_esports`, `flight`, `fitness_center`, `child_care`, `phone_android`,
  `volunteer_activism`.

Each key maps to the `Icons` constant of the same name.

Palette, in order: `#0B7A75`, `#E53935`, `#D81B60`, `#8E24AA`, `#5E35B1`, `#1E88E5`, `#00897B`, `#43A047`,
`#7CB342`, `#FB8C00`, `#6D4C41`, `#546E7A`.

Selection rules:
- `missingFrom` matches on type + level + `normalizeName`; existing archived categories count as existing.
  - A template sub is offered with `existingParentId`/`existingParentName` when its parent exists and is active.
  - It is not offered when its parent exists but is archived.
  - When its parent is missing, it is offered under that parent's template node.
- `toDrafts` emits checked nodes, parents before subs:
  - one `newId()` per draft;
  - `parentId` = `existingParentId` or the new id of its parent node;
  - `sortOrder` continues from `nextSortOrder(existing, …)` per sibling group, in node order;
  - names trimmed.
- Template node keys look like `'tpl:expense:Makan & Minum'` and `'tpl:expense:Transportasi/Bensin'`; custom keys
  `'custom:1'`, `'custom:2'`…

- [ ] **Step 1: Write the failing tests**

  `category_templates_test.dart`:
  - Names and order equal the D5 list exactly.
  - Every template icon key is in `kCategoryIcons` and every color is in `kCategoryColors`.
  - Each sub's color equals its parent's.
  - `categoryIcon('nope') == Icons.category`.

  `category_tree_test.dart`:
  - `normalizeName('  Makan   &  Minum ') == 'makan & minum'`.
  - `activeTree` orders parents `[sort 0 'Transportasi', sort 0 'belanja', sort 1 'Makan']` as `belanja, Transportasi, Makan`.
    Each parent's active subs follow it with `depth == 1`. Archived and other-type rows are excluded.
    `isFirst`/`isLast` hold per sibling group.
  - `archivedOf` returns only archived rows of that type, sorted by name.
  - `nextSortOrder` gives 0 with no siblings, `max + 1` otherwise, and counts archived siblings.
  - `reorderSiblings` on A, B, C (all sort 0): moving C up returns `{'C': 1, 'B': 2}`; moving A up returns `{}`.
    Siblings of another parent or type are ignored.

  `category_selection_test.dart`:
  - `fromTemplates`: every node is unchecked and `hasCheckedExpense` is false.
  - Toggling `'Jajan & kopi'` checks it and `'Makan & Minum'`. Unchecking `'Makan & Minum'` unchecks both
    and any custom sub under it.
  - Only `'Gaji'` checked → `hasChecked` true, `hasCheckedExpense` false.
  - `addCustom(name: 'Kopi', type: expense, parentKey: <Makan & Minum key>, …)` gives a checked node and
    checks its parent.
  - `toDrafts` with nothing existing:
    - parents come before subs;
    - each sub's `parentId` equals its parent draft's `id`;
    - `newId` is called once per checked node;
    - sibling `sortOrder` runs 0, 1, 2 in template order.
  - `missingFrom` with existing `'makan & minum'` (expense, active) and its sub `'Jajan & Kopi'`:
    - `'Makan & Minum'` and `'Jajan & kopi'` are not offered;
    - `'Makan di luar'` is offered with `existingParentId` set;
    - its draft's `sortOrder` equals `nextSortOrder` for that parent.
  - `missingFrom` with an archived `'Transportasi'`: neither it nor its subs are offered.
  - An expense category named `'Gaji'` does not hide the income template `'Gaji'`.

- [ ] **Step 2: Run to verify they fail** — Run: `flutter test test/features/categories` — Expected: FAIL.

- [ ] **Step 3: Implement the four files**

- [ ] **Step 4: Run tests** — Run: `flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`

- [ ] **Step 5: Commit** — message `Categories domain: D5 templates, icons and colors, tree, selection`.

### Task 6: Category screens

**Files:**
- Create: `app/lib/features/categories/presentation/category_form.dart`, `category_selection_list.dart`
- Modify: `app/lib/features/categories/presentation/kategori_screen.dart`, `category_form_screen.dart`,
  `template_screen.dart`
- Test: `app/test/features/categories/category_form_test.dart`, `kategori_screen_test.dart`,
  `template_screen_test.dart`

**Interfaces:**
- Consumes: `categoriesProvider` and its methods (Task 2); everything in Task 5; `Routes` (Task 3);
  `AppFailure`, `ContentWidth` (Task 1); `Uuid().v4` for new ids.
- Produces (also used by Task 7):
  ```dart
  class ParentOption { const ParentOption(this.key, this.label); final String key; final String label; }
  class CategoryFormResult { const CategoryFormResult({required this.name, required this.type, this.parentKey,
    required this.icon, required this.color}); final String name; final CategoryType type;
    final String? parentKey; final String icon; final String color; }
  class CategoryForm extends StatefulWidget {
    const CategoryForm({super.key, required this.type, this.allowTypeChoice = false,
      required this.parentOptionsFor, this.initial, this.canHaveParent = true,
      required this.submitLabel, required this.onSubmit});
    final CategoryType type; final bool allowTypeChoice;
    final List<ParentOption> Function(CategoryType type) parentOptionsFor;
    final CategoryFormResult? initial; final bool canHaveParent; final String submitLabel;
    final Future<void> Function(CategoryFormResult result) onSubmit;   // may throw AppFailure
  }
  class CategorySelectionList extends StatelessWidget {
    const CategorySelectionList({super.key, required this.selection, required this.onToggle});
    final CategorySelection selection; final ValueChanged<String> onToggle;
  }
  class CategoryFormScreen extends ConsumerWidget { const CategoryFormScreen({super.key, this.categoryId, this.type}); }
  ```

`CategoryForm` (copy is exact):
- `'Nama kategori'`, maxLength 40; error `'Nama wajib diisi'`.
- `'Pengeluaran'`/`'Pemasukan'` segmented control, only when `allowTypeChoice`. Changing the type clears the
  chosen parent and re-reads `parentOptionsFor`.
- `'Induk (opsional)'` dropdown: first item `'Tanpa induk'`, then the given options. When `!canHaveParent`, the
  dropdown is replaced by `'Kategori ini punya sub-kategori, jadi tidak bisa dijadikan sub.'`.
- `'Ikon'`: a grid of `kCategoryIcons`. `'Warna'`: circles of `kCategoryColors`. Defaults are
  `kDefaultCategoryIcon` and the first color.
- Submit is disabled while invalid or running; a thrown `AppFailure` message shows and re-enables it.

`CategorySelectionList`:
- Sections `'Pengeluaran'` and `'Pemasukan'`, each omitted when empty.
- One `CheckboxListTile` per node (`Key('select-<key>')`) with a colored icon avatar. Subs of a node are
  indented under it.
- A node with `existingParentName` shows the subtitle `'Sub dari <nama>'`.

`KategoriScreen`:
- AppBar `'Kategori'` with an `Icons.playlist_add` action (tooltip `'Tambah dari template'`) that pushes
  `/kategori/template`.
- Tabs `'Pengeluaran'` / `'Pemasukan'`. FAB `'Kategori baru'` pushes `Routes.kategoriBaruFor(<current tab>)`.
- Each tab lists `activeTree` rows. Depth-1 rows are indented 32. Leading is a `CircleAvatar` with
  `categoryColor` and `categoryIcon`.
- Row menu: `'Ubah'`, `'Pindah ke atas'` (disabled when `isFirst`), `'Pindah ke bawah'` (disabled when
  `isLast`), `'Arsipkan'`, `'Hapus'`. Tapping a row pushes `Routes.kategoriUbah(id)`.
- Moving calls `reorder(reorderSiblings(all, id, ∓1))`.
- A collapsed `'Diarsipkan (n)'` section lists `archivedOf` rows (subtitle `'Sub dari <induk>'` for subs)
  with menu `'Pulihkan'`, `'Hapus'`.
- Hapus:
  - Confirm first: `'Hapus kategori?'` / `'Kategori "<nama>" akan dihapus.'` / `'Batal'`, `'Hapus'`.
  - If that fails with `offersArchive`: `'Tidak bisa dihapus'` / `'Kategori ini sudah dipakai. Arsipkan saja?'` /
    `'Batal'`, `'Arsipkan'`.
  - Other failures show a SnackBar with the message.

`CategoryFormScreen`:
- AppBar `'Kategori baru'` / `'Ubah kategori'`.
- The type comes from the `jenis` query parameter (new) or from the category (edit); there is no type field.
- `parentOptionsFor` = active top-level categories of that type, minus the edited one.
- `canHaveParent` = the edited category has no subs (archived subs included).
- New: `createMany([CategoryDraft(id: null, …, sortOrder: nextSortOrder(all, type: t, parentId: p))])`.
- Edit: `update(id, draft)`. `sortOrder` is kept unless the parent changed; then it becomes `nextSortOrder`
  for the new parent.
- Pops on success.

`TemplateScreen`:
- AppBar `'Tambah dari template'`; local state `CategorySelection.missingFrom(kCategoryTemplates, all)`.
- With no node: `'Semua kategori template sudah ada.'`.
- Bottom `FilledButton` `'Tambah'`, enabled when `hasChecked` and not saving. It calls
  `createMany(selection.toDrafts(existing: all, newId: …))`, then pops.

- [ ] **Step 1: Write the failing tests**

  `category_form_test.dart` (standalone):
  - Simpan is disabled for a whitespace name.
  - The Induk dropdown lists `'Tanpa induk'` plus the given options; choosing one returns its `parentKey`.
  - `canHaveParent: false` shows the note and no dropdown.
  - With `allowTypeChoice`, switching to `'Pemasukan'` calls `parentOptionsFor(CategoryType.income)` and
    clears the chosen parent.
  - Two taps while `onSubmit` waits → one call.

  `kategori_screen_test.dart` (`pumpApp`; seeded with Makan & Minum (expense, sort 0) and its subs
  Jajan & kopi and Makan di luar, Transportasi (expense, sort 1), Gaji (income), archived `'Lama'` (expense);
  open the Kategori tab):
  - Pengeluaran shows Makan & Minum, Jajan & kopi, Makan di luar, Transportasi in that order.
    `'Gaji'` appears only on Pemasukan; `'Lama'` only after expanding `'Diarsipkan (1)'`.
  - `'Pindah ke bawah'` on Makan & Minum sets `lastReorder == {<tr id>: 0, <mm id>: 1}` and Transportasi moves above it.
  - `'Arsipkan'` with `failNext` DS201 → a SnackBar with the DS201 text.
  - `'Hapus'` with `failNext` `'23503'` → `'Kategori ini sudah dipakai. Arsipkan saja?'` → `'Arsipkan'` logs `setArchived`.
  - Restoring an archived sub with `failNext` DS204 → `'Pulihkan kategori induknya dulu.'`.
  - The FAB on Pemasukan opens `'Kategori baru'`. Saving `'Bonus'` creates a draft with
    `type == CategoryType.income`, `parentId == null` and `sortOrder == 1`.

  `template_screen_test.dart` (`pumpApp`):
  - With Makan & Minum existing: `'Makan di luar'` is offered with `'Sub dari Makan & Minum'`, and
    `'Makan & Minum'` is not offered.
  - Ticking `'Bensin'` (its parent `'Transportasi'` becomes checked) and `'Kesehatan'`, then `'Tambah'`, creates
    `'Transportasi'`, `'Kesehatan'`, `'Bensin'` in one `createMany`. Bensin's `parentId` is Transportasi's new id.
    The screen pops.
  - `Tambah writes once`: two taps while `hold` is pending → one `'createMany:…'`.
  - When every template exists: `'Semua kategori template sudah ada.'`.

- [ ] **Step 2: Run to verify they fail** — Run: `flutter test test/features/categories` — Expected: FAIL.

- [ ] **Step 3: Implement `CategoryForm`, `CategorySelectionList`, `KategoriScreen`, `CategoryFormScreen`, `TemplateScreen`**

- [ ] **Step 4: Run tests** — Run: `flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`

- [ ] **Step 5: Commit** — message `Kategori: tree, form, order, archive, delete, templates`.

### Task 7: Onboarding screens and the new-user flow

**Files:**
- Modify: `app/lib/features/onboarding/onboarding_wallet_screen.dart`, `onboarding_category_screen.dart`, `CLAUDE.md`
- Test: `app/test/features/onboarding/onboarding_test.dart`

**Interfaces:**
- Consumes: `WalletForm` (Task 4); `CategoryForm`, `ParentOption`, `CategoryFormResult`,
  `CategorySelectionList` (Task 6); `CategorySelection`, `kCategoryTemplates` (Task 5); the controllers
  (Task 2); the redirect (Task 3). Neither screen navigates by itself: after a write the setup status
  changes and the router moves on.

`OnboardingWalletScreen`:
- AppBar `'Buat dompet pertama'` with Keluar.
- Intro `'Dompet adalah tempat uangmu: rekening bank, e-wallet, atau tunai. Kamu bisa menambah dompet lain nanti.'`.
- `WalletForm(submitLabel: 'Simpan & lanjut', onSubmit: walletsController.create)`.

`OnboardingCategoryScreen`:
- AppBar `'Pilih kategori'` with Keluar.
- Intro `'Centang kategori yang kamu pakai, atau buat sendiri. Minimal satu kategori pengeluaran.'`.
- Local state `CategorySelection.fromTemplates(kCategoryTemplates)` shown by `CategorySelectionList`.
- `OutlinedButton.icon` `'Buat kategori sendiri'` opens a scroll-controlled modal bottom sheet with
  `CategoryForm(allowTypeChoice: true, submitLabel: 'Tambah', …)`:
  - `parentOptionsFor` = the selection's top-level nodes of that type, as (key, name);
  - the result goes to `addCustom`.
- Bottom `FilledButton` `'Lanjut'`, enabled when `hasCheckedExpense` and not saving. While disabled, the helper
  `'Pilih minimal satu kategori pengeluaran.'` shows.
- Lanjut calls `categoriesController.createMany(selection.toDrafts(existing: const [], newId: …))`.
  A failure shows its message and keeps the selection.

- [ ] **Step 1: Write the failing tests**

  `onboarding_test.dart` (`pumpApp`):
  - New user, full flow:
    1. `'Buat dompet pertama'`; type `'BCA'`, tap `'Simpan & lanjut'` → `'Pilih kategori'`.
    2. `'Lanjut'` is disabled; ticking `'Gaji'` keeps it disabled and the helper visible.
    3. Ticking `'Jajan & kopi'` also checks `'Makan & Minum'` and enables `'Lanjut'`.
    4. Tapping it → one `'createMany:3'` with Makan & Minum before Jajan & kopi; Beranda shows with the NavigationBar.
  - `Lanjut writes once on double tap` (`hold`).
  - Resume: a wallet exists but no categories → the app opens on `'Pilih kategori'`.
  - Custom: `'Buat kategori sendiri'` → name `'Kopi'`, `'Pengeluaran'`, Induk `'Makan & Minum'`, `'Tambah'`:
    - `'Kopi'` and `'Makan & Minum'` are checked;
    - after Lanjut, the Kopi draft's `parentId` equals the Makan & Minum draft's `id`.
  - Lanjut failing (`failNext` network) shows `'Tidak ada koneksi internet. Coba lagi.'` and stays on `'Pilih kategori'`.
  - Keluar on either onboarding screen → `'Masuk dengan Google'`.
  - On a 1200×800 surface, the onboarding category screen's `ContentWidth` child is at most 720 wide.

- [ ] **Step 2: Run to verify they fail** — Run: `flutter test test/features/onboarding` — Expected: FAIL.

- [ ] **Step 3: Implement both screens**

- [ ] **Step 4: Update `CLAUDE.md`**

  - Under "Struktur", add `app/lib/core/` (rupiah, dates, Indonesian error copy in `errors.dart`, `ContentWidth`)
    and `app/lib/features/` (auth, onboarding, wallets, categories, home, transactions).
  - Under "Perintah", add `dart run build_runner build --delete-conflicting-outputs   # setelah mengubah model freezed`.

- [ ] **Step 5: Run tests** — Run: `flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`

- [ ] **Step 6: Commit** — message `Onboarding: first wallet and category picker`.

## Final checks

- [ ] `cd app && flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`
- [ ] `supabase db reset && supabase test db` — Expected: `Files=6, Tests=178`, `Result: PASS`
- [ ] `deno task test` (repo root) — Expected: `82 passed`
- [ ] `grep -rn "package:flutter/material.dart" app/lib app/test` — Expected: no output.
- [ ] `grep -rnw "double" app/lib` — Expected: only layout values (`kMaxContentWidth`, sizes), never money.
- [ ] Push `claude/zen-bohr-lcm299`; then
  `git fetch origin development && git merge-base --is-ancestor origin/development HEAD && git push origin HEAD:development`.
- [ ] Ask the user to try Part 2 on the phone (`flutter run --dart-define-from-file=env/dev.json`): first
  wallet, categories, Dompet and Kategori actions, and the Scan button. The Phase 3 end confirmation comes
  after Part 3.
