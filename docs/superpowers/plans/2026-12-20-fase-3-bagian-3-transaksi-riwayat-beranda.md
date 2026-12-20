# Fase 3 Bagian 3 — Tambah transaksi, Riwayat, Beranda — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The user records expenses, income and transfers by hand, finds, edits and deletes them in
Riwayat, and sees balances and this month's spending on Beranda.

**Architecture:** One `TransactionRepository` over the Phase 3 RPCs, behind Riverpod. `walletsProvider`
stays the only source of balances, so Beranda, Dompet and the form cannot disagree. Every write goes
through `TransactionActions`, which reloads balances, the month total and Riwayat. The form edits a plain
`TransactionDraft` whose `problem` getter decides whether Simpan is enabled. One small migration makes
creating a transaction safe to repeat.

**Tech Stack:** Flutter 3.50.3 / Dart 3.14.3, `material_ui`, `flutter_riverpod` 3.5, `go_router` 18,
`supabase_flutter` 2, `intl`, `freezed`, `uuid`; Postgres + pgTAP. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-19-fase-3-pencatatan-manual-design.md` (§2 items 5–9, §4, §7.3,
§7.4, §8, §9). Database contract: `PLAN.md` §6 "Aturan Fase 3".

## Global Constraints

- Money is `int` rupiah / `bigint`, never `double`. Shown as `Rp25.000`.
- All UI text in Bahasa Indonesia, exactly as quoted here; code and comments in English.
- Import Material only from `package:material_ui/material_ui.dart`.
- Every screen's content sits in `ContentWidth` (max 720 dp, centered).
- Schema changes only in the new migration of Task 1. Applied migrations are never edited.
- **User decision (2026-12-20):** a repeated save must never create a second transaction, enforced in the
  database. Applying the migration to cloud needs the user's explicit yes at that moment (Final checks).
- **Docker:** the user allowed it briefly, for the database tests only. Start it when Task 1 needs it, and
  stop it again (`supabase stop`, then quit Docker Desktop) as soon as those tests pass.
- Database errors reach the user only as `AppFailure.message`.
- Timestamps go to the database through `toDbTimestamp`. New transactions default to the current minute
  (`truncateToMinute`), so one made in the same minute as its wallet still counts.
- Work on branch `development` (CLAUDE.md). If `git branch --show-current` prints `main`, run
  `git switch development` first; both pointed at `7b18eca` when this plan was written.
- No commits while working: the user tries the app first and then says when to commit.
- `flutter`/`dart` commands run from `app/`; after changing a freezed model run
  `dart run build_runner build --delete-conflicting-outputs`.

## Review Focus

1. Onboarding only requires an expense category, so the Pemasukan tab can have nothing to choose.
   Expected: a way to create one, and nothing already typed is lost.
   → Task 4, `no income category: offers to create one and keeps the input`.
2. The reply is lost after the server saved, and the user taps Simpan again (perhaps after a correction).
   Expected: one transaction, with the latest values.
   → Task 1 pgTAP, Task 4 `a retry after a lost reply reuses the id`.
3. A pasted amount with decimals: `Rp 25.000,00`, or m-BCA's `Rp 150,000.00`. Expected: 25.000 and
   150.000, not a hundred times more. → Task 2, `pasted decimals are dropped`.
4. A transaction dated before the wallet's opening balance. Expected: the form says the balance will not
   change. → Task 4, `says when the balance will not change`.
5. The wallet or category used as a Riwayat filter is deleted in its own tab, while Riwayat stays alive.
   Expected: the filter drops; no crash. → Task 5, `a deleted filter choice falls back to all`.

## Not in this part

- Receipts and transfer proofs. `update_transaction_with_lines` rewrites lines without `qty`, `unit_price`
  and `line_kind`; harmless now because every transaction is manual, but Phase 4 must fix it before
  scanned transactions can be edited.
- Paging in Riwayat: one month is loaded at once. The API returns at most 1,000 rows, so only a month with
  more than 1,000 transactions would miss its oldest ones.
- A "discard changes?" question when leaving a half-filled form; the wallet and category forms have none.

## File structure

```
supabase/migrations/<version>_idempotent_create_transaction.sql   p_id on create_transaction_with_lines
app/lib/core/money.dart                      pasted decimals, cursor position (modified)
app/lib/core/dates.dart                      month and day helpers (modified)
app/lib/core/clock.dart                      clockProvider
app/lib/core/widgets/date_time_field.dart    DateTimeField (moved out of WalletForm)
app/lib/core/widgets/rupiah_field.dart       RupiahField (moved out of WalletForm)
app/lib/features/transactions/
  domain/transaction.dart                    TransactionType, TransactionLine, Transaction
  domain/transaction_draft.dart              LineDraft, TransactionDraft
  domain/transaction_options.dart            what the form offers and warns about
  domain/history.dart                        HistoryFilter, filtering, grouping, row text
  data/transaction_repository.dart           interface + provider
  data/supabase_transaction_repository.dart
  application/transactions.dart              providers + TransactionActions
  presentation/transaction_form.dart         TransactionForm
  presentation/line_editor.dart              one split line
  presentation/transaction_form_screen.dart  Tambah / Ubah / Hapus
  presentation/riwayat_screen.dart           replaces the placeholder
app/lib/features/home/home_screen.dart       Beranda (modified)
app/lib/app/router.dart, app/lib/main.dart   routes, repository override (modified)
app/test/helpers/                            FakeTransactionRepository, fixtures, pumpApp (modified)
```

---

### Task 1: Creating a transaction is safe to repeat

**Files:**
- Create: `supabase/migrations/<version>_idempotent_create_transaction.sql`
  (name it with `supabase migration new idempotent_create_transaction`)
- Modify: `PLAN.md` §6 (function list, `DS304` row)
- Test: `supabase/tests/database/transaction_rpc.test.sql`, `supabase/tests/database/balances.test.sql`

**Interfaces:**
- Produces: `public.create_transaction_with_lines(p_type, p_wallet_id, p_occurred_at, p_lines,
  p_to_wallet_id, p_amount, p_merchant_or_party, p_note, p_id uuid default null) returns uuid`.
  - `p_id` null: behaves as before.
  - `p_id` new: the transaction gets that id.
  - `p_id` already belongs to the caller: the transaction is brought to the given values through
    `update_transaction_with_lines`, and the same id is returned. A different type raises `DS304`.

- [ ] **Step 1: Start the database**

  Start Docker Desktop, wait until `docker info` succeeds, then run `supabase db start` and
  `supabase test db`. Expected: `Files=6, Tests=178`, `Result: PASS`. This is also the first real run of the
  two category cases written in Part 2; if one fails, fix that before going on.

- [ ] **Step 2: Write the failing tests**

  `transaction_rpc.test.sql`, `plan(44)` → `plan(51)`, new section just before "Owner checks as user B"
  (user A is signed in). Run `set constraints all immediate; set constraints all deferred;` after each
  successful call. `<id>` is `a2000000-0000-0000-0000-000000000001`, Kopi is `…0002`, BCA `…000a`, GoPay `…000b`:

  1. Create expense, BCA, Kopi 10000, `p_id => <id>` → `is(…, <id>)`.
  2. The same call again → `is(…, <id>)`.
  3. Transactions with `<id>` and their lines: `'1/1'`.
  4. Create again with `<id>`, GoPay, Kopi 12000; then `total_amount || '/' || wallet_id` is `12000/` + GoPay's id.
  5. Create with `<id>` as `income` with a Gaji line → `throws_ok` `'DS304'`.
  6. Create with `p_id => current_setting('test.b_tx')::uuid` → `throws_ok` `'23505'` (another user's id).
  7. `pg_proc` holds exactly one `public.create_transaction_with_lines`, and `anon` cannot execute it
     (one `ok` with both conditions; use `has_function_privilege`).

  `balances.test.sql`, `plan(34)` → `plan(37)`, at the end of "Monthly totals and dated edges". Today no test
  notices when the receiving side of a transfer is wrong:

  1. `lives_ok`: transfer 10000 from BCA to Tunai at `2026-12-20 09:00+07`.
  2. BCA is `940000`.
  3. Tunai is `-33000`, "a transfer raises the destination balance".

- [ ] **Step 3: Run to verify they fail** — Run: `supabase test db`
  Expected: `transaction_rpc.test.sql` fails with `function … does not exist`; `balances.test.sql` passes (it
  covers existing behavior). Prove the new balance test can fail: in the local database only, recreate
  `v_wallet_balances` without its `to_wallet_id` branch, see assertion 3 fail, then `supabase db reset`.

- [ ] **Step 4: Write the migration**

  Drop the 8-argument function first; keeping it would leave two overloads, and the API rejects an
  ambiguous call. Recreate it with the body from `20261219122653_phase3_manual_recording.sql` plus:
  - this block, before any other check:

    ```sql
    if p_id is not null then
      select t.type into v_existing_type
        from public.transactions t
       where t.id = p_id and t.user_id = auth.uid();
      if found then
        if v_existing_type <> p_type then
          raise exception using errcode = 'DS304', message = 'A transaction type cannot be changed';
        end if;
        perform public.update_transaction_with_lines(
          p_id, p_wallet_id, p_occurred_at, p_lines, p_to_wallet_id, p_amount, p_merchant_or_party, p_note);
        return p_id;
      end if;
    end if;
    ```
  - `id` in the header insert: `coalesce(p_id, gen_random_uuid())`.
  - The same `security invoker`, `set search_path = ''`, `revoke … from public, anon` and
    `grant execute … to authenticated`, with the new signature.

- [ ] **Step 5: Run the tests** — Run: `supabase db reset && supabase test db`
  Expected: `Files=6, Tests=188`, `Result: PASS`.

- [ ] **Step 6: Document it** — In `PLAN.md` §6, add `p_id` to the function's signature with one sentence on
  what repeating a call does, and extend the `DS304` row to "Update, atau create ulang dengan `p_id` yang sama, mengubah `type`".

- [ ] **Step 7: Stop Docker** — `supabase stop`, quit Docker Desktop. Run: `docker info`
  Expected: an error that the daemon cannot be reached.

---

### Task 2: Core: amounts, months, shared fields

**Files:**
- Modify: `app/lib/core/money.dart`, `app/lib/core/dates.dart`,
  `app/lib/features/wallets/presentation/wallet_form.dart`
- Create: `app/lib/core/clock.dart`, `app/lib/core/widgets/date_time_field.dart`,
  `app/lib/core/widgets/rupiah_field.dart`
- Test: `app/test/core/money_test.dart`, `app/test/core/dates_test.dart`

**Interfaces:**
- Produces:
  ```dart
  // dates.dart — everything in device-local time
  DateTime dayOf(DateTime t);                          // midnight
  DateTime monthOf(DateTime t);                        // first day of the month, midnight
  DateTime addMonths(DateTime month, int delta);
  ({DateTime from, DateTime to}) monthRange(DateTime month);   // half-open
  String formatMonth(DateTime month);                  // 'Desember 2026'
  String formatDay(DateTime day, {required DateTime today});   // 'Hari ini' | 'Kemarin' | 'Sabtu, 19 Des 2026'

  // clock.dart
  final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

  // widgets
  typedef DateTimePicker = Future<DateTime?> Function(BuildContext context, DateTime initial);
  class DateTimeField extends StatelessWidget {
    const DateTimeField({super.key, required this.label, required this.value, required this.lastDate,
      required this.onChanged, this.helperText, this.errorText, this.pick});   // pick: DateTimePicker?
  }
  class RupiahField extends StatelessWidget {
    const RupiahField({super.key, required this.controller, required this.label, this.onChanged});
  }
  ```

- [ ] **Step 1: Write the failing tests**

  `money_test.dart`:
  - `pasted decimals are dropped`: `'Rp 25.000,00'` → `'25.000'`; `'Rp 150,000.00'` → `'150.000'`;
    `'25.000,5'` → `'25.000'`; `'1,250,000'` → `'1.250.000'`; `parseRupiah('Rp25.000,00')` is `25000`.
  - `backspace is not read as decimals`: `'25.00'` (from `'25.000'`) → `'2.500'`.
  - `the cursor stays where the user types`, with explicit old and new values:
    - typing `5` after the `1` of `1.000` (new text `15.000`, cursor 2) → offset 2;
    - deleting the `5` of `15.000` (new text `1.000`, cursor 1) → offset 1;
    - backspacing the dot of `1.250` (new text `1250`, cursor 1) → text `1.250`, offset 1.

  `dates_test.dart`:
  - `monthRange(DateTime(2026, 12))` is `2026-12-01` to `2027-01-01`; `addMonths(DateTime(2026, 1), -1)` is `2025-12-01`.
  - `monthOf` of a UTC time uses the device-local month.
  - `formatMonth(DateTime(2026, 12))` is `'Desember 2026'`.
  - `formatDay` with today `2026-12-20`: `'Hari ini'`, `'Kemarin'`, and `'Jumat, 18 Des 2026'` for the 18th;
    with today `2027-01-01`, the 31st is `'Kemarin'`.

- [ ] **Step 2: Run to verify they fail** — Run: `flutter test test/core` — Expected: FAIL on the new cases only.

- [ ] **Step 3: Implement the helpers**

  - Decimals: the last separator followed by exactly 1–2 digits at the end of the text starts a decimal part
    when it is a comma, or when it is a dot and the text also contains a comma. The formatter itself only
    ever writes dots, so a lone dot always groups.
  - Cursor: the leftmost position that keeps the same number of digits to its right as in the new value.

- [ ] **Step 4: Extract the fields** — Move the money `TextField`, the date `InkWell` and `_pickDateThenTime`
  from `WalletForm` into the two widgets and use them there. `WalletForm` keeps its constructor, its
  `opening-date` key and its behavior. `lastDate` replaces the picker's hard-coded "today".

- [ ] **Step 5: Run the tests** — Run: `flutter analyze && flutter test`
  Expected: `No issues found!`, all pass; `wallet_form_test.dart` is unchanged.

---

### Task 3: Transaction model, repository, providers

**Files:**
- Create: `domain/transaction.dart`, `domain/transaction_draft.dart`, `data/transaction_repository.dart`,
  `data/supabase_transaction_repository.dart`, `application/transactions.dart` (all in
  `app/lib/features/transactions/`), `app/test/helpers/fake_transaction_repository.dart`
- Modify: `app/lib/main.dart`, `app/lib/features/wallets/application/wallets_controller.dart`,
  `app/test/helpers/app_harness.dart`, `fixtures.dart`, `fake_wallet_repository.dart`
- Test: `app/test/features/transactions/transaction_draft_test.dart`, `transactions_provider_test.dart`,
  `app/test/features/supabase_repositories_test.dart`

**Interfaces:**
- Consumes: Task 1's `p_id`; `monthOf`, `addMonths`, `monthRange`, `toDbTimestamp`, `clockProvider`.
- Produces:
  ```dart
  enum TransactionType { expense('Pengeluaran', CategoryType.expense), income('Pemasukan', CategoryType.income),
    transfer('Pindah dana', null); final String label; final CategoryType? categoryType; }

  class TransactionLine { String id; String categoryId; String? description; int amount; int sortOrder; }
  class Transaction { String id; TransactionType type; String walletId; String? toWalletId; DateTime occurredAt;
    int totalAmount; String? merchantOrParty; String? note; List<TransactionLine> lines; }  // json: transaction_lines

  class LineDraft { String? categoryId; int? amount; String description = ''; }
  class TransactionDraft { TransactionType type; String? walletId; String? toWalletId; DateTime occurredAt;
    int? transferAmount; List<LineDraft> lines = []; String merchant = ''; String note = '';
    int get total;                                   // lines, or transferAmount; 0 while empty
    String? get problem;                             // null when it can be saved
    Map<String, Object?> toCreateParams(String id);  // p_id, p_type, …
    Map<String, Object?> toUpdateParams(String id);  // the same without p_type
  }

  abstract class TransactionRepository {             // throws AppFailure only
    Future<List<Transaction>> listBetween(DateTime from, DateTime to);   // newest first
    Future<int> expenseTotalBetween(DateTime from, DateTime to);
    Future<void> create(String id, TransactionDraft draft);
    Future<void> update(String id, TransactionDraft draft);
    Future<void> delete(String id);
  }
  final transactionRepositoryProvider;

  typedef MonthExpense = ({DateTime month, int total});
  final historyMonthProvider;        // NotifierProvider<HistoryMonth, DateTime>; HistoryMonth.move(int delta)
  final monthTransactionsProvider;   // FutureProvider.autoDispose.family<List<Transaction>, DateTime>
  final monthExpenseProvider;        // FutureProvider.autoDispose<MonthExpense>, the clock's month
  final transactionActionsProvider;  // Provider<TransactionActions>
  class TransactionActions {
    Future<void> create(String id, TransactionDraft draft);
    Future<void> edit(String id, TransactionDraft draft);
    Future<void> delete(String id);
    Future<void> refresh();          // pull to refresh; throws AppFailure
  }
  // WalletsController
  Future<void> reload();             // fetches, then replaces the list; on failure throws and keeps the list
  ```
  All models are freezed, like `Wallet` and `WalletDraft`.

`problem`, first match wins:

| Type | Condition | Text |
| --- | --- | --- |
| expense / income | no wallet | `Pilih dompet.` |
| expense / income | no lines, or a line without category | `Pilih kategori untuk setiap baris.` |
| expense / income | a line without amount, or 0 | `Isi jumlah setiap baris, lebih dari Rp0.` |
| transfer | no source | `Pilih dompet asal.` |
| transfer | no destination | `Pilih dompet tujuan.` |
| transfer | both the same | `Dompet tujuan harus berbeda dari dompet asal.` |
| transfer | no amount, or 0 | `Isi jumlah, lebih dari Rp0.` |

- [ ] **Step 1: Extend the test helpers**

  - `FakeTransactionRepository`, in the style of the other fakes (`calls`, `failNext`, `listError`, `hold`,
    `lastId`, `lastDraft`). `listBetween` and `expenseTotalBetween` compute from its stored transactions;
    `create` with a known id replaces it. `loseNextReply` saves and then throws the network `AppFailure`.
  - `FakeWalletRepository.setBalance(String id, int balance)`.
  - Fixtures `testTransaction(…)` and `testLine(…)`.
  - `pumpApp` gains `transactions` and `now` (default `DateTime(2026, 12, 19, 14, 5)`, overriding `clockProvider`).

- [ ] **Step 2: Write the failing tests**

  `transaction_draft_test.dart`:
  - One case per row of the `problem` table; null for a valid expense, income and transfer. An expense with
    no lines at all gives `Pilih kategori untuk setiap baris.`
  - `total` of lines 43000, 20000 and an empty one is 63000.
  - `toCreateParams` of an expense that still carries a `toWalletId` and `transferAmount` from the other tab
    sends both as null; a transfer sends `p_lines: []`, `p_merchant_or_party: null`, and its amount as `p_amount`.
  - Amounts are sent as `int`, `p_occurred_at` ends in `Z`, a blank description is null.

  `supabase_repositories_test.dart`:
  - `listBetween` is one `GET /rest/v1/transactions` whose `select` embeds `transaction_lines`, with
    `occurred_at` filters `gte` and `lt`, ordered by `occurred_at.desc` then `created_at.desc`, and the lines by
    `sort_order.asc`. A sample response parses into a `Transaction` with two lines.
  - `create` and `update` post the draft's params to their RPC; `expenseTotalBetween` returns the RPC's
    number; `delete` is `DELETE … id=eq.t1`.

  `transactions_provider_test.dart` (`ProviderContainer`):
  - After `create`, `walletsProvider` and `monthExpenseProvider` hold the new values when the future completes.
  - A rejected write rethrows and reloads nothing (`walletsProvider` keeps its list, no extra `list` call).
  - A failed reload after a successful write does not make the write throw.
  - `refresh` without internet throws and leaves `walletsProvider` with its data, not an error.
  - `monthExpenseProvider` asks for `[2026-12-01, 2027-01-01)` and reports the month it belongs to.
  - After user A signs out and user B signs in, B never reads A's total or list, not even while loading,
    and `historyMonthProvider` is back at the current month.

- [ ] **Step 3: Run to verify they fail** — Run: `flutter test test/features/transactions test/features/supabase_repositories_test.dart`
  Expected: FAIL (missing files).

- [ ] **Step 4: Implement**

  - The three read providers watch `currentUserIdProvider`; without a user they give an empty list or 0.
  - Keying the list by month (a family) matters: one provider that follows the selected month would show
    December's rows under "November" while loading.
  - After a successful write: invalidate `walletsProvider`, `monthExpenseProvider` and the whole
    `monthTransactionsProvider` family, then wait for the wallets, the expense total and the selected month in
    parallel, ignoring their errors (they stay in the providers). A failed write touches nothing: reloading
    without internet would throw the user out of the form.
  - `refresh`: `WalletsController.reload()` first; only when that succeeds, invalidate the other two.
  - Override `transactionRepositoryProvider` in `main.dart`.

- [ ] **Step 5: Generate and run** — Run: `dart run build_runner build --delete-conflicting-outputs && flutter analyze && flutter test`
  Expected: `No issues found!`, all pass.

---

### Task 4: Tambah, Ubah, Hapus

**Files:**
- Create: `domain/transaction_options.dart`, `presentation/transaction_form.dart`, `presentation/line_editor.dart`,
  `presentation/transaction_form_screen.dart` (in `app/lib/features/transactions/`)
- Modify: `app/lib/app/router.dart`
- Test: `app/test/features/transactions/transaction_options_test.dart`, `transaction_form_test.dart`,
  `transaction_form_screen_test.dart`

**Interfaces:**
- Consumes: Tasks 2 and 3; `activeTree`, `sortedWallets`, `confirm`, `runOrExplain`.
- Produces:
  ```dart
  // router.dart; fixed path before ':id', both above the shell like the other forms
  static const transaksiBaru = '/transaksi/baru';
  static String transaksiUbah(String id) => '/transaksi/$id';

  // transaction_options.dart
  List<Wallet> walletOptions(List<Wallet> all, {String? keepId, String? exceptId});
  List<CategoryRow> categoryOptions(List<Category> all, CategoryType type, {Set<String> keepIds = const {}});
  List<Wallet> walletsNotAffected(TransactionDraft draft, List<Wallet> all);

  class TransactionForm extends StatefulWidget {
    const TransactionForm({super.key, this.initial, required this.wallets, required this.categories,
      required this.now, required this.onSubmit, required this.onCreateWallet,
      required this.onCreateCategory, this.pickDateTime});
    final Transaction? initial;
    final List<Wallet> wallets;                    // archived ones included
    final List<Category> categories;               // archived ones included
    final DateTime Function() now;
    final Future<void> Function(TransactionDraft draft) onSubmit;   // may throw AppFailure
    final VoidCallback onCreateWallet;
    final void Function(CategoryType type) onCreateCategory;
    final DateTimePicker? pickDateTime;
  }
  class TransactionFormScreen extends ConsumerStatefulWidget {
    const TransactionFormScreen({super.key, this.transactionId});
  }
  ```

**Form, top to bottom**

- Type: `SegmentedButton` with the three labels, starting at Pengeluaran. Hidden when editing.
- Pengeluaran / Pemasukan: `Dompet` · date `Tanggal` · `Toko / penerima (opsional)` (Pemasukan:
  `Dari siapa (opsional)`) · the lines · `+ Tambah baris` · `Total` · `Catatan (opsional)`.
- Each line: `Kategori`, `Jumlah`, `Deskripsi (opsional)`, and a remove button (tooltip `Hapus baris`) only
  while there is more than one line.
- Pindah dana: `Dari dompet` · `Ke dompet` · `Jumlah` · date `Tanggal` · `Catatan (opsional)`.
- Then, when it applies, the balance notice, the error, and `Simpan`. While `problem` is not null, Simpan is
  disabled and the problem text stands above it.
- Text limits: merchant 80, description 80, note 200 characters.
- Keys: `tx-wallet`, `tx-to-wallet`, `tx-date`, `tx-transfer-amount`, `tx-total`, `tx-form-error`;
  `line-category-N`, `line-amount-N`, `line-description-N`, `line-remove-N`.

**Rules**

- Defaults: the primary wallet, the current minute, one empty line. `lastDate` is one year after now: future
  dates are allowed (the spec counts them), but a mistyped decade is not.
- A wallet option reads `BCA · Rp1.250.000`. An archived wallet or category is offered only when the edited
  transaction already uses it (wallets: in the same role), with ` (diarsipkan)` after its name.
- Category options are the tree of the current type, subs indented; parents can be chosen too.
- `Ke dompet` leaves out the source. Choosing the current destination as the source clears the destination.
- Switching type keeps everything typed. Each line remembers its category per type, so switching back
  restores it.
- Nothing to choose from: Pindah dana with fewer than two active wallets shows
  `Pindah dana butuh minimal dua dompet aktif.` with a `Buat dompet` button; a type without active
  categories shows `Belum ada kategori pemasukan.` (or `pengeluaran`) with a `Buat kategori` button.
- Balance notice, when `occurredAt` is before the opening time of a chosen wallet:
  `Waktu ini sebelum saldo awal BCA. Transaksi tetap dicatat, tetapi saldo BCA tidak berubah.`
  (two wallets: `BCA dan GoPay`).
- A second tap on Simpan is ignored; after a failure the form is usable again with its input. Same pattern
  as `WalletForm`.

**Screen**

- Titles `Tambah transaksi`, `Ubah pengeluaran`, `Ubah pemasukan`, `Ubah pindah dana`.
- Add: the id is one `Uuid().v4()` made when the screen opens, so every retry sends the same one.
- Edit: reads the transaction once, in `initState`, from `monthTransactionsProvider(historyMonth)`. A reload
  that moves it to another month must not replace the form. Not found → `Transaksi tidak ditemukan.`
- Delete: app bar button (tooltip `Hapus`), then `confirm` with title `Hapus transaksi?`, message
  `Saldo dompet akan menyesuaikan. Transaksi yang dihapus tidak bisa dikembalikan.`, action `Hapus`.
- After saving: back, with SnackBar `Transaksi disimpan`. After deleting: back, with `Transaksi dihapus`.

- [ ] **Step 1: Write the failing option tests** — `transaction_options_test.dart`
  - `walletOptions`: active only, primary first; `keepId` adds one archived wallet; `exceptId` leaves one out.
  - `categoryOptions`: the tree of one type; `keepIds` adds an archived sub; nothing of the other type.
  - `walletsNotAffected`: occurred one minute before the opening time → that wallet; exactly at it → none;
    for a transfer each wallet is judged on its own opening time.

- [ ] **Step 2: Write the failing form tests** — `transaction_form_test.dart`
  - Starts on Pengeluaran with the primary wallet, `19 Des 2026, 14.05`, one line, and Simpan disabled with
    `Pilih kategori untuk setiap baris.`
  - Split: lines of 43.000 and 20.000 in two categories → `tx-total` shows `Rp63.000`, Simpan enabled, and the
    submitted draft holds both lines in order.
  - Removing the first of two lines keeps the second line's category, amount and description.
  - Another wallet chosen → the draft has that `walletId`.
  - Switching to Pemasukan and back keeps amounts and restores the expense categories.
  - `no income category: offers to create one and keeps the input`: `Buat kategori` calls
    `onCreateCategory(income)`; rebuilding the form with an income category shows it, and the amount is still there.
  - Transfer: destination options leave out the source; choosing the destination as the source clears it and
    shows `Pilih dompet tujuan.`; one active wallet → the `Buat dompet` message.
  - `says when the balance will not change`, via `pickDateTime` to before the opening time.
  - Editing: no type selector, everything prefilled, an archived wallet and category still selected and marked.
  - Double tap writes once (`hold`); a rejected save shows its message, keeps the input and can be retried.

- [ ] **Step 3: Write the failing screen tests** — `transaction_form_screen_test.dart` (`pumpApp`, pushing the route)
  - Saving an expense → one `create`, back on the previous screen, `Transaksi disimpan`.
  - `a retry after a lost reply reuses the id`: `loseNextReply`, Simpan, correct the amount, Simpan → two calls
    with the same id, and the fake holds one transaction with the corrected amount.
  - Creating an income category from the form returns to it with the typed amount still there.
  - Editing the date into another month → saved and back, without `Transaksi tidak ditemukan.` in any frame.
  - Delete: `Batal` writes nothing; `Hapus` → one `delete`, back, `Transaksi dihapus`.
  - An unknown id shows `Transaksi tidak ditemukan.`
  - On 1200×800 the form is at most 720 wide; on 360×640 with text scale 1.3 nothing overflows.

- [ ] **Step 4: Run to verify they fail** — Run: `flutter test test/features/transactions` — Expected: FAIL.

- [ ] **Step 5: Implement the options, the form, the screen and the routes**

  Give each line its own state object holding its controllers and `Map<CategoryType, String>` of categories,
  and key its widget by that object, so removing a line cannot shift text between lines.

- [ ] **Step 6: Run the tests** — Run: `flutter analyze && flutter test` — Expected: `No issues found!`, all pass.

---

### Task 5: Riwayat

**Files:**
- Create: `app/lib/features/transactions/domain/history.dart`
- Modify: `app/lib/features/transactions/presentation/riwayat_screen.dart`
- Test: `app/test/features/transactions/history_test.dart`, `riwayat_screen_test.dart`

**Interfaces:**
- Consumes: `historyMonthProvider`, `monthTransactionsProvider`, `Routes.transaksiBaru`, `Routes.transaksiUbah`.
- Produces:
  ```dart
  class HistoryFilter { const HistoryFilter({this.walletId, this.categoryId}); bool get isEmpty; }
  List<Transaction> filterTransactions(List<Transaction> all, HistoryFilter filter, List<Category> categories);
  List<({DateTime day, List<Transaction> items})> groupByDay(List<Transaction> newestFirst);
  ({String title, String subtitle, String amount}) describeTransaction(
      Transaction t, {required List<Wallet> wallets, required List<Category> categories});
  ```

**Behavior**

- Top: previous / `Desember 2026` / next (tooltips `Bulan sebelumnya`, `Bulan berikutnya`). Future months can be
  opened, because future-dated transactions already count in the balance.
- Two dropdowns, `Dompet` (`Semua dompet`) and `Kategori` (`Semua kategori`), archived choices included with
  ` (diarsipkan)`. The filter stays when the month changes.
- Wallet filter: source or destination. Category filter: a parent includes its subs; transfers drop out. A
  split transaction matches when one line does, and still shows its full total.
- Days under `formatDay` headings, newest first, grouped by device-local date.

| | Title | Subtitle | Amount |
| --- | --- | --- | --- |
| Expense | merchant, else first line's description, else category name | `Jajan & kopi · BCA` | `−Rp25.000`, `colorScheme.error` |
| Income | same | `Gaji · BCA` | `+Rp5.000.000`, green `0xFF2E7D32` |
| Transfer | `BCA → GoPay` | `Pindah dana` | `Rp50.000`, normal text color |

- Lines in more than one category: `Beberapa kategori` instead of the category name.
- Tap a row → Ubah. Floating button `Tambah` (`heroTag: null`, as on the other tabs) → `Routes.transaksiBaru`.
- Empty month: `Belum ada transaksi di Desember 2026.` Filter without matches:
  `Tidak ada transaksi yang cocok dengan filter.` with a `Hapus filter` button.
- Load failure: the failure's message with `Coba lagi`; the month and filter controls stay usable.

- [ ] **Step 1: Write the failing domain tests** — `history_test.dart`
  - `filterTransactions`: wallet as source and as destination; parent includes subs; a sub excludes its
    siblings; transfers drop out under a category filter; both filters together.
  - `groupByDay`: 23:59 and 00:00 local fall on different days; order is kept.
  - `describeTransaction`: every row of the table, each title fallback, `Beberapa kategori`, and two lines in the
    same category showing that category's name. The minus is `−` (U+2212).

- [ ] **Step 2: Write the failing screen tests** — `riwayat_screen_test.dart` (`pumpApp`)
  - December shows its transactions under `Hari ini` and `Kemarin`; the previous month shows November's.
  - While November is loading, no December row is visible.
  - Filter by wallet, then by parent category; `Hapus filter` brings everything back.
  - `a deleted filter choice falls back to all`: filter on an unused wallet, delete it in the Dompet tab, return →
    `Semua dompet`, all rows, no exception. The same for a category.
  - Tap a row → `Ubah pengeluaran`; save another wallet → the row shows the new wallet's name.
  - Empty month, no match, and load failure with a working `Coba lagi`.
  - Two very long names and a 15-digit amount do not overflow at 360 wide.

- [ ] **Step 3: Run to verify they fail** — Run: `flutter test test/features/transactions` — Expected: FAIL on the new files.

- [ ] **Step 4: Implement** — The chosen filter is screen state. Before every use, drop ids that are no
  longer in the loaded wallets or categories; a dropdown whose value is not among its items throws.

- [ ] **Step 5: Run the tests** — Run: `flutter analyze && flutter test` — Expected: `No issues found!`, all pass.

---

### Task 6: Beranda

**Files:**
- Modify: `app/lib/features/home/home_screen.dart`, `CLAUDE.md`, `PLAN.md` §10
- Test: `app/test/features/home/home_screen_test.dart`

**Interfaces:**
- Consumes: `walletsProvider`, `monthExpenseProvider`, `transactionActionsProvider`, `ScanGate`, `Routes.transaksiBaru`.

**Content, top to bottom** (the app bar keeps its Keluar button)

- `Total saldo` with the sum of the active wallets' balances.
- The active wallets in `sortedWallets` order, with the same star as on Dompet, each with its balance.
- `Pengeluaran bulan ini` with the total, and `Desember 2026` below it, taken from `MonthExpense.month` so the
  label always belongs to the number. Failure: `Gagal memuat` with `Coba lagi`, in that card only.
- The Scan button (`ScanGate`, unchanged), then `Masuk sebagai …` in small text.
- Floating button `Tambah` (`heroTag: null`). `RefreshIndicator` around the list calls
  `TransactionActions.refresh` through `runOrExplain`.

- [ ] **Step 1: Write the failing tests** — `home_screen_test.dart` (`pumpApp`)
  - BCA 1.000.000, GoPay −50.000 and an archived wallet of 999.000 → `Total saldo` is `Rp950.000`, and the
    archived wallet is not listed.
  - Only this month's expenses count: income, a transfer and a November expense leave the total alone.
  - `Tambah` → record an expense (the fake balance is set before Simpan) → back on Beranda with the new balance
    and total; the Dompet tab shows the same balance.
  - `pull to refresh without internet keeps the data`: the balance stays, SnackBar
    `Tidak ada koneksi internet. Coba lagi.`, and not the `Gagal memuat data` screen.
  - Only the expense total fails → `Gagal memuat` in its card, balances visible, `Coba lagi` works.
  - A pull to refresh after the clock has moved to January shows `Januari 2027`.
  - The content is at most 720 wide on 1200×800, and 15-digit balances do not overflow at 360 wide.

- [ ] **Step 2: Run to verify they fail** — Run: `flutter test test/features/home` — Expected: FAIL on the new file.

- [ ] **Step 3: Implement** — The list needs `AlwaysScrollableScrollPhysics`, or a short page cannot be pulled.

- [ ] **Step 4: Update the docs**
  - `CLAUDE.md`, "Keputusan": `| — | Simpan ulang transaksi (2026-12-20) | Tidak boleh mencatat dua kali: aplikasi mengirim ID transaksi (p_id) dan database memperbarui transaksi yang sudah ada |`.
  - `PLAN.md` §10 Fase 3: tick the finished boxes. The phase itself is confirmed by the user, not by this step.

- [ ] **Step 5: Run the tests** — Run: `flutter analyze && flutter test` — Expected: `No issues found!`, all pass.

---

## Final checks

- [ ] `cd app && flutter analyze && flutter test` — Expected: `No issues found!`, `All tests passed!`
- [ ] `deno task test` (repo root) — Expected: `82 passed`.
- [ ] `grep -rn "package:flutter/material.dart" app/lib app/test` — Expected: no output.
- [ ] `grep -rnw "double" app/lib` — Expected: layout values only, never money.
- [ ] Docker is off.
- [ ] Review the whole diff against this plan and the spec.
- [ ] **Ask the user** for permission to apply the migration to the cloud project `danasense`. Without it every
  Simpan in the new app fails, because the cloud function does not know `p_id`. After applying, compare with
  `list_migrations` and rename the local file if the cloud recorded another version.
- [ ] The user tries it on the emulator or phone: an expense split over two lines, an income, a transfer, a change
  of wallet on an old transaction (both balances move), a delete, the Riwayat filters, and Beranda. These are
  real data in their cloud account.
- [ ] When the user confirms, Phase 3 is done (spec §9). Commit when they ask for it.
