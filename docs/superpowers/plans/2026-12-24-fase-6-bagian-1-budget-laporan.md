# Phase 6 Part 1: Budgets and Reports Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The user sets a budget per parent category for each month, sees what is left, and sees where the money went:
per category for one month, and the total of six months.

**Architecture:** One database function returns the expenses per category for six months; the app adds the month's
budgets and the current category tree. `MonthReport` turns those three into every number on the screens, without
Flutter. Beranda and Laporan read the same loaded data, so they cannot show different totals.

**Tech Stack:** Flutter 3.50, Dart 3.14, Riverpod 3, go_router, Supabase (Postgres 17, pgTAP). No new packages.

**Spec:** `docs/superpowers/specs/2026-12-24-fase-6-budget-laporan-rilis-design.md` (§3 to §8.2, §10, §11, §13). CSV
export (§8.3, §9) is Part 2 and the release (§12) is Part 3.

## Global Constraints

- Money is `int` rupiah in Dart and `bigint` in Postgres, never `double`. A `double` only sets the size of a bar.
- UI text in Indonesian, exactly as in the spec. Code and comments in English.
- Material comes from `package:material_ui/material_ui.dart`. Design v3 widgets and `AppColors` only.
- Repositories throw `AppFailure` only.
- Months are device-local, through `monthOf`, `addMonths` and `monthRange`, as in Riwayat.
- Schema changes only in the new migration file. Applied migrations are never edited.
- Text at 200% never cuts off an amount. A mark is always icon and text, never colour alone.
- Docker runs only for Task 1 and is stopped right after it. Nothing goes to the cloud without the user's explicit yes.
- No commits while working: the user tries the app first and then says when to commit. Branch `development`.

## Choices this plan adds to the spec

For the user to check while reading. Once approved, they are written into the spec in Task 8.

1. **Beranda takes its total from the report**, not from `expense_total_between`. One source means the two screens
   cannot differ. The old function stays in the database for the app version that is installed now.
2. **"Hapus budget" asks first:** `Hapus budget?` / `Pengeluaran di kategori ini tidak ikut terhapus.`
3. **A category opens its breakdown only when a sub-category has spending that month.** With spending on the parent
   alone there is nothing to break down.
4. **The bars of "Pengeluaran per kategori" are drawn against the largest category**, so small ones stay visible. The
   percentages are of the month's total.
5. **The amount in "Tren 6 bulan" stands above the bars with its month**, `Desember 2026 · Rp1.250.000`, because it
   does not fit above one narrow bar at large text. Tapping another bar shows that month; tapping it again goes back.
6. **Spending in a category the app does not know yet** (made on another phone) is shown as "Kategori lain", so the
   list always adds up to the total.
7. **An archived category without a budget** is listed with its spending but cannot be tapped.

## Review Focus

1. Editing the budget of an archived category: a `BEFORE INSERT` trigger also fires for an upsert that ends as an
   update, so a plain check would refuse it. → Task 1 `an existing budget of an archived category can be changed`.
2. Midnight on the last day of the month: Beranda must move to the new month after a refresh. → Task 4 `a refresh in a
   new month shows that month` (exists; must keep passing).
3. The save reply of a budget is lost and the user saves again. → Task 2 `saving a budget is an upsert`, Task 6 `a
   lost reply can be repeated`.
4. A transaction is saved or deleted while Laporan data is loaded: budget and total change on Beranda. → Task 4 `a new
   expense lowers what is left of the budget`.
5. The user goes back while a budget is being saved: nothing else may be closed. → Task 6 `going back during a save
   closes only the sheet`.

## File Structure

```
supabase/migrations/<timestamp>_budgets_and_reports.sql   new
supabase/tests/database/reports.test.sql                  new
app/lib/core/
  dates.dart                        + toDbDate
  errors.dart                       + DS501, DS502
  widgets/month_strip.dart          moved from features/transactions/presentation
  widgets/screen_message.dart       moved out of riwayat_screen.dart (was _Message)
  widgets/edit_sheet.dart           openEditSheet, amountText, EditFields moved from receipt_amount_sheets.dart
app/lib/features/budgets/
  domain/budget.dart                Budget
  data/budget_repository.dart, supabase_budget_repository.dart
  application/budget_actions.dart   save, delete, copy; then reload
  presentation/budget_progress.dart BudgetBar, BudgetStatus: "Sisa …" / "Lewat …"
  presentation/budget_view.dart     "Budget" in Laporan
  presentation/budget_sheet.dart    "Budget Makan & Minum"
app/lib/features/reports/
  domain/month_report.dart          every number, no Flutter
  data/report_repository.dart, supabase_report_repository.dart
  application/report_data.dart      currentMonthProvider, reportDataProvider
  presentation/laporan_screen.dart  month, Budget | Grafik, loading and errors
  presentation/chart_view.dart      "Grafik"
app/test/helpers/fake_budget_repository.dart, fake_report_repository.dart   new
```

---

### Task 1: Database function and budget rules (needs Docker)

**Files:**
- Create: `supabase/migrations/<timestamp>_budgets_and_reports.sql` (name from `supabase migration new budgets_and_reports`)
- Test: `supabase/tests/database/reports.test.sql`

**Interfaces:**
- Produces: `public.expense_by_category(p_bounds timestamptz[]) returns table (period int, category_id uuid, amount
  bigint)`; errors `DS501` (not an expense parent) and `DS502` (new budget, archived category).

- [ ] **Step 1: Start Docker and the database** (`supabase db start`) and run `supabase test db`. Expected: 259 tests pass.
- [ ] **Step 2: Write the failing tests** in the style of `balances.test.sql` (users A and B, `pg_temp.login_as`). User
  A has parents `Makan`, `Transport`, `Lama` (archived after its first budget), sub `Kopi` under `Makan`, and income
  `Gaji`. Bounds: `array['2026-11-01+07', '2026-12-01+07', '2027-01-01+07']::timestamptz[]`.

| Test | Expected |
| --- | --- |
| an expense at `2026-12-01 00:00+07` | period 2 |
| an expense at `2026-11-30 23:59+07` | period 1 |
| an expense at `2027-01-01 00:00+07` and one at `2026-10-31 23:59+07` | in no period |
| a receipt split over `Makan` and `Kopi` | two rows, each with its own amount |
| an income and a transfer | no rows |
| a proof saved with a fee through `save_proof_transaction` | the fee in its own category |
| an expense before the wallet's opening date | counted |
| the sum of period 2 | equals `expense_total_between('2026-12-01+07', '2027-01-01+07')` |
| logged in as B | none of A's rows |
| called with `p_bounds` from `json_to_record('{"p_bounds": ["2026-11-30T17:00:00.000Z", …]}')`, as the API does | the same rows |
| `anon` calls the function | `42501` |
| a budget for `Kopi`, and one for `Gaji` | `DS501` |
| a new budget for `Lama` | `DS502` |
| an existing budget of an archived category can be changed, with `insert … on conflict (user_id, category_id, month) do update` | the new amount, one row |
| the same budget moved to another month | `DS502` |
| the same budget deleted | no rows left |
| `insert … on conflict do nothing` on an existing budget | the old amount stays |
| deleting `Transport` while it has a budget | `23503` |

- [ ] **Step 3: Run** `supabase test db`. Expected: `reports.test.sql` fails with `function
  public.expense_by_category(timestamp with time zone[]) does not exist`; the other files pass.
- [ ] **Step 4: Write the migration.** The header lists `DS501` and `DS502` as the Phase 3 header does.

```sql
create function public.expense_by_category(p_bounds timestamptz[])
returns table (period int, category_id uuid, amount bigint)
language sql stable security invoker set search_path = ''
as $$
  select width_bucket(t.occurred_at, p_bounds), l.category_id, sum(l.amount)::bigint
    from public.transactions t
    join public.transaction_lines l on l.transaction_id = t.id
   where t.type = 'expense'
     and t.occurred_at >= p_bounds[1]
     and t.occurred_at < p_bounds[cardinality(p_bounds)]
   group by 1, 2;
$$;
```

  Revoke from `public, anon`; grant execute to `authenticated`. Trigger function `public.budgets_check_rules()`, before
  insert or update on `budgets`, as the caller, revoked from everyone. It returns `new` when the category is not visible:
  `budgets_check_owner` fires first (alphabetical order) and has already raised `42501`. `DS502` is raised only when the
  category is archived **and** no budget exists yet for `(new.user_id, new.category_id, new.month)`; that one condition
  covers the upsert, an ordinary update and a moved month.
- [ ] **Step 5: Run** `supabase db reset` and `supabase test db`. Expected: all files pass.
- [ ] **Step 6: Stop the database** (`supabase stop`) **and Docker.** Expected: `docker ps` cannot connect.

---

### Task 2: Budgets and expenses from the database

**Files:**
- Create: `app/lib/features/budgets/domain/budget.dart`, `app/lib/features/budgets/data/budget_repository.dart`,
  `app/lib/features/budgets/data/supabase_budget_repository.dart`, `app/lib/features/reports/data/report_repository.dart`,
  `app/lib/features/reports/data/supabase_report_repository.dart`
- Modify: `app/lib/core/dates.dart`, `app/lib/core/errors.dart`, `app/lib/main.dart`
- Test: `app/test/features/supabase_repositories_test.dart`, `app/test/core/dates_test.dart`, `app/test/core/errors_test.dart`

**Interfaces:**
- Produces:

```dart
/// `2026-12-01`, a Postgres `date`. No time zone is applied.
String toDbDate(DateTime day);

@immutable
class Budget {
  const Budget({required this.categoryId, required this.month, required this.amount});
  factory Budget.fromRow(Map<String, Object?> row);   // month: device-local midnight on day 1
  final String categoryId;
  final DateTime month;
  final int amount;
  // == and hashCode over all three
}

abstract class BudgetRepository {
  Future<List<Budget>> listFor(List<DateTime> months);
  Future<void> save(Budget budget);                   // adds or replaces
  Future<void> addMissing(List<Budget> budgets);      // never changes an existing one
  Future<void> delete(String categoryId, DateTime month);
}

typedef CategoryExpense = ({DateTime month, String categoryId, int amount});

abstract class ReportRepository {
  /// Expenses per category for each of [months], consecutive and oldest first.
  Future<List<CategoryExpense>> expensesByCategory(List<DateTime> months);
}
```

  plus `budgetRepositoryProvider` and `reportRepositoryProvider`, which throw until `main()` overrides them.

- [ ] **Step 1: Write the failing tests.**

```dart
test('toDbDate is the calendar day, whatever the time zone', () {
  expect(toDbDate(DateTime(2026, 12)), '2026-12-01');
  expect(toDbDate(DateTime(2027, 1, 9)), '2027-01-09');
});

test('budgets: saving a budget is an upsert', () async {
  await SupabaseBudgetRepository(client).save(
    Budget(categoryId: 'c1', month: DateTime(2026, 12), amount: 1500000),
  );
  final request = requests.single;
  expect(sent(request), 'POST /rest/v1/budgets');
  expect(request.url.queryParameters['on_conflict'], 'user_id,category_id,month');
  expect(request.headers['Prefer'], contains('resolution=merge-duplicates'));
  expect(jsonDecode(request.body), {'category_id': 'c1', 'month': '2026-12-01', 'amount': 1500000});
});
```

  And, in the same style: `budgets: copying ignores the ones that exist` (`resolution=ignore-duplicates`, body is a list,
  no `user_id` in it or in `columns`); `budgets: an empty copy sends nothing`; `budgets: reads the asked months` (`month`
  is `in.("2026-11-01","2026-12-01")` or the unquoted form the client sends; a row becomes `Budget` with month
  `DateTime(2026, 12)`); `budgets: deletes one category of one month` (`category_id=eq.c1`, `month=eq.2026-12-01`);
  `reports: sends the bounds and names the months` (months October to December 2026: body `{'p_bounds':
  [toDbTimestamp(1 Oct), …, toDbTimestamp(1 Jan 2027)]}`, a row with `period` 3 becomes month `DateTime(2026, 12)`).
- [ ] **Step 2: Run** `flutter test test/core test/features/supabase_repositories_test.dart`. Expected: does not compile,
  `SupabaseBudgetRepository` and `toDbDate` are not defined.
- [ ] **Step 3: Implement.** Every call goes through `guardDb`. Messages in `errors.dart`:
  - `DS501`: `Budget hanya bisa dipasang di kategori pengeluaran induk.`
  - `DS502`: `Kategori ini sudah diarsipkan, jadi tidak bisa diberi budget baru.`
- [ ] **Step 4: Run the same tests.** Expected: pass.

---

### Task 3: Every number of a report

**Files:**
- Create: `app/lib/features/reports/domain/month_report.dart`
- Test: `app/test/features/reports/month_report_test.dart`

**Interfaces:**
- Consumes: `Budget`, `CategoryExpense` (Task 2); `activeTree`, `archivedOf` (`category_tree.dart`).
- Produces:

```dart
const int kTrendMonths = 6;

class MonthReport {
  factory MonthReport({
    required DateTime month,
    required List<CategoryExpense> expenses,   // of the six months ending at [month]
    required List<Budget> budgets,             // of [month] and the month before
    required List<Category> categories,
  });
  final DateTime month;
  final int total;
  final List<BudgetRow> budgeted, unbudgeted;
  final BudgetProgress? progress;              // null without a budget
  final List<Budget> copyable;                 // ready to save for [month]
  final List<CategoryShare> shares;            // largest first
  final List<({DateTime month, int total})> trend;   // six, oldest first
}

class BudgetProgress {
  const BudgetProgress({required this.spent, required this.amount});
  final int spent, amount;
  int get remaining;        // below zero when over
  bool get isOver;          // remaining < 0
  double get fraction;      // spent / amount, 0 to 1, for a bar
}

class BudgetRow {
  final Category category;
  final int? amount;        // null without a budget
  final int spent, previousSpent;
  BudgetProgress? get progress;
  bool get canEdit;         // has a budget, or is not archived
}

class CategoryShare {
  final Category? category; // null: a category the app does not know
  final int amount;
  final List<CategoryShare> subs;   // empty when no sub has spending
  final bool isDirect;      // "Tanpa sub-kategori"
}

/// `42%`, `<1%`, or `0%` for nothing. Half rounds up.
String percentLabel(int part, int total);
```

- [ ] **Step 1: Write the failing tests.** Categories: `Makan` (c1, subs `Kopi` c2 and `Dapur` c3), `Transport` (c4),
  `Tagihan` (c5), archived `Lama` (c6). Month December 2026.

| Test | Expected |
| --- | --- |
| c1 10.000, c2 20.000, c3 5.000; budget c1 100.000 | `Makan` spent 35.000, remaining 65.000, fraction 0,35 |
| spent equals the budget | remaining 0, `isOver` false |
| spent 155.000 of 100.000 | remaining −55.000, `isOver` true, fraction 1 |
| budgets for c1 and c4, spending in c5 | `progress` counts c1 and c4 only; c5 is in `unbudgeted` with its spending |
| no budgets | `progress` null, all active parents in `unbudgeted` in Kategori order |
| c6 with a budget; c6 with spending only; c6 with neither | in `budgeted`, `canEdit` true; in `unbudgeted`, `canEdit` false; nowhere |
| c4 was made a sub of c1, and has an old budget | that budget is in neither list; c4's spending counts in c1, also in the trend and `previousSpent` |
| budgets in November for c1, c4 and archived c6; in December for c1 | `copyable` is c4, with month December |
| November spending of c2 | `previousSpent` of c1 |
| `shares` | largest first; ties by name; nothing for a category without spending; `subs` of c1 also largest first, the direct 10.000 with `isDirect` |
| spending on c1 alone | `subs` empty |
| spending in unknown id `cX` | one share without a category; `total` equals the sum of `shares` |
| month February 2027 | trend September 2026 to February 2027, a month without spending is 0 |
| `percentLabel(1, 3)`, `(1, 200)`, `(1, 100)`, `(1, 40)`, `(5, 5)`, `(0, 5)`, `(0, 0)` | `33%`, `<1%`, `1%`, `3%`, `100%`, `0%`, `0%` |

  `<1%` is for everything above zero and below one percent, also when it would round up to 1.
- [ ] **Step 2: Run** `flutter test test/features/reports/month_report_test.dart`. Expected: does not compile,
  `MonthReport` is not defined.
- [ ] **Step 3: Implement.** A category's root is its `parentId`, or itself. Percentages with integers only:
  `(part * 200 + total) ~/ (total * 2)`; amounts have at most 15 digits, so this fits an `int`.
- [ ] **Step 4: Run the same tests.** Expected: pass.

---

### Task 4: Load once, show on Beranda, reload after every write

**Files:**
- Create: `app/lib/features/reports/application/report_data.dart`, `app/lib/features/budgets/application/budget_actions.dart`,
  `app/lib/features/budgets/presentation/budget_progress.dart`, `app/test/helpers/fake_budget_repository.dart`,
  `app/test/helpers/fake_report_repository.dart`
- Modify: `app/lib/features/transactions/application/transactions.dart` (`monthExpenseProvider` and `MonthExpense` go),
  `app/lib/features/transactions/data/*.dart` and its case in `supabase_repositories_test.dart` (`expenseTotalBetween`
  goes), `app/lib/features/home/home_screen.dart`,
  `app/test/helpers/app_harness.dart`, `app/test/helpers/fake_transaction_repository.dart`
- Test: `app/test/features/transactions/transactions_provider_test.dart`, `app/test/features/home/home_screen_test.dart`,
  `app/test/features/budgets/budget_actions_test.dart`

**Interfaces:**
- Consumes: Task 2 repositories, Task 3 `MonthReport`, `BudgetProgress`.
- Produces:

```dart
/// The month of today. Reloaded with the reports, so a refresh after midnight moves on.
final currentMonthProvider = Provider.autoDispose<DateTime>(…);

typedef ReportData = ({DateTime month, List<CategoryExpense> expenses, List<Budget> budgets});
final reportDataProvider = FutureProvider.autoDispose.family<ReportData, DateTime>(…);   // key: the month

final budgetActionsProvider = Provider<BudgetActions>(…);
class BudgetActions {
  Future<void> save(Budget budget);
  Future<void> delete(Budget budget);
  Future<void> copy(List<Budget> budgets);
}

class BudgetBar extends StatelessWidget { const BudgetBar(BudgetProgress progress); }
class BudgetStatus extends StatelessWidget {  // "Sisa Rp815.000", or the icon and "Lewat Rp55.000"
  const BudgetStatus(BudgetProgress progress, {bool long = false});   // long: "Sisa budget Rp815.000"
}
```

  `pumpApp` gets `FakeBudgetRepository? budgets`. `FakeReportRepository(transactions)` adds up the lines of the fake
  transactions, and throws `transactions.expenseError` and waits on `transactions.holdReads`, so most Beranda tests stay
  as they are. `FakeBudgetRepository` records `calls` and has `failNext`, `loseNextReply` and `hold`, like the others.

- [ ] **Step 1: Write the failing tests.**
  - Providers: replace the `monthExpenseProvider` cases with the same cases on
    `reportDataProvider(currentMonth)`: up to date after create, edit and delete; a rejected write reloads nothing; a
    failed reload does not fail the write.
  - `BudgetActions`: after `save`, `delete` and `copy` the data of that month and of the next one is new (the next one
    offers to copy it); a rejected write throws and keeps the old data.
  - Beranda: `without a budget the card has no bar`; `the card shows what is left of the budget` (budget 100.000, spent
    35.000: `Sisa budget Rp65.000`); `over the budget: an icon and words` (`Lewat budget Rp5.000`, icon
    `Icons.error_outline_rounded`); `a new expense lowers what is left of the budget`; `a month without spending but
    with a budget`: `Rp0` and `Sisa budget Rp100.000`.
- [ ] **Step 2: Run** the three test files. Expected: they do not compile, the new names are not defined.
- [ ] **Step 3: Implement.** `reportDataProvider` asks for `kTrendMonths` months ending at the key and the budgets of the
  key and the month before it, both at once (`Future.wait`). `TransactionActions._reloadTransactions` invalidates
  `currentMonthProvider` and `reportDataProvider`, and waits for the current month with the existing `_settled`.
  `BudgetActions` writes, invalidates `reportDataProvider` and waits in the same way; move `_settled` to
  `core/settled.dart` as `settled` for both.
- [ ] **Step 4: Run** `flutter test`. Expected: all pass, including `a refresh in a new month shows that month`.

---

### Task 5: Laporan and its Budget view

**Files:**
- Create: `app/lib/features/reports/presentation/laporan_screen.dart`, `app/lib/features/budgets/presentation/budget_view.dart`,
  `app/lib/core/widgets/screen_message.dart`
- Move: `month_strip.dart` and its test to `core/widgets/`
- Modify: `app/lib/app/router.dart` (`Routes.laporan = '/laporan'`), `app/lib/features/home/home_screen.dart`,
  `app/lib/features/transactions/presentation/riwayat_screen.dart`
- Test: `app/test/features/reports/laporan_screen_test.dart`, `app/test/features/home/home_screen_test.dart`

**Interfaces:**
- Consumes: `reportDataProvider`, `currentMonthProvider`, `MonthReport`, `BudgetBar`, `BudgetStatus`.
- Produces: `LaporanScreen()`; `List<Widget> budgetSlivers(BuildContext, MonthReport, {required void Function(BudgetRow)
  onEdit, required VoidCallback? onCopy})`; keys `budget-row-<categoryId>`, `budget-summary`, `copy-budgets`.

- [ ] **Step 1: Move `MonthStrip` and `ScreenMessage`** without changing them. Run the Riwayat and strip tests. Expected:
  pass, only imports changed.
- [ ] **Step 2: Write the failing tests.**

| Test | Expected |
| --- | --- |
| tapping the month card opens Laporan on this month | replaces the Riwayat case; `month-2026-12` selected, Budget selected; back returns to Beranda |
| the summary | `Sisa Rp65.000`, `Terpakai Rp35.000 dari Rp100.000`; the bar is 35% filled |
| over the budget | the icon, `Lewat Rp55.000`, a full bar in `colors.danger` |
| a month without budgets | `Belum ada budget untuk Desember 2026.` and the parents under `Belum ada budget` |
| a parent without a budget, with and without spending | `Terpakai Rp20.000`; no amount |
| an archived category | `Lama (diarsipkan)`; not a button without a budget |
| another month | its own numbers; while it loads, a progress indicator and no amount |
| a failed load | the failure's message and `Coba lagi`, which loads again |
| pull to refresh without internet | the SnackBar, and the old numbers stay |
| screen reader | one node per row: `Makan, Sisa Rp65.000, Rp35.000 dari Rp100.000`, a button |

- [ ] **Step 3: Run them.** Expected: fail, `LaporanScreen` is not defined.
- [ ] **Step 4: Implement.** `LargeTitleScaffold(title: 'Laporan', leading: back, namesRoute: true, onRefresh: …)`, keyed on
  the month only so changing the view keeps the pill's animation. The month and the view live in the screen's state.
  `onRefresh` runs `TransactionActions.refresh`, then waits for the shown month. Beranda pushes the route.
- [ ] **Step 5: Run** `flutter test`. Expected: all pass.

---

### Task 6: Set, change, delete and copy budgets

**Files:**
- Create: `app/lib/features/budgets/presentation/budget_sheet.dart`, `app/lib/core/widgets/edit_sheet.dart`
- Modify: `app/lib/features/reports/presentation/laporan_screen.dart`, `app/lib/features/scan/presentation/receipt_amount_sheets.dart`,
  `receipt_item_sheet.dart`, `proof_sheets.dart` (imports)
- Test: `app/test/features/budgets/budget_sheet_test.dart`

**Interfaces:**
- Consumes: `BudgetActions`, `BudgetRow`, `MonthReport.copyable`, `openEditSheet`, `amountText`, `EditFields`.
- Produces: `Future<void> editBudget(BuildContext context, BudgetRow row, DateTime month)`; keys `budget-field`,
  `budget-error`.

- [ ] **Step 1: Move `openEditSheet`, `amountText` and `EditFields`** to `core/widgets/edit_sheet.dart`. Run the scan tests.
  Expected: pass, only imports changed.
- [ ] **Step 2: Write the failing tests.**
  - `a new budget`: tap the row, title `Budget Makan`, type 1500000, Simpan: the repository gets
    `Budget(categoryId: 'c1', month: DateTime(2026, 12), amount: 1500000)`, the sheet closes, `Budget disimpan`, the row
    moves to the list with a budget.
  - `it shows this month and the month before`: `Terpakai di Desember 2026` with `Rp35.000`, `Terpakai di November 2026`
    with `Rp80.000`.
  - `an empty or zero amount cannot be saved`: Simpan is disabled.
  - `Hapus budget`: only with a budget; asks as in choice 2; `Budget dihapus`; the row moves to "Belum ada budget".
  - `a failed save keeps what was typed`: the message in the sheet (`expectErrorShown`), Simpan works again.
  - `a lost reply can be repeated`: `loseNextReply`, save twice, one budget.
  - `two taps save once`: `hold`; one call.
  - `going back during a save closes only the sheet`: `hold`, back, release: Laporan is still open.
  - `Salin dari bulan lalu`: shown only with something to copy; one tap copies and shows `2 budget disalin dari November
    2026.`; a budget that exists keeps its amount; the button is gone afterwards; a failure shows the SnackBar.
- [ ] **Step 3: Run them.** Expected: fail, `editBudget` is not defined.
- [ ] **Step 4: Implement** the sheet as the transaction form does it: busy state, message in the sheet, and it closes
  itself only while it is the current route.
- [ ] **Step 5: Run** `flutter test`. Expected: all pass.

---

### Task 7: The Grafik view

**Files:**
- Create: `app/lib/features/reports/presentation/chart_view.dart`
- Modify: `app/lib/features/reports/presentation/laporan_screen.dart`
- Test: `app/test/features/reports/chart_view_test.dart`

**Interfaces:**
- Consumes: `MonthReport.shares`, `.trend`, `.total`, `percentLabel`, `CategoryAvatar`.
- Produces: `class ChartView extends StatefulWidget { const ChartView(MonthReport report); }`; keys
  `share-<categoryId>`, `share-other`, `share-bar-<categoryId>`, `trend-<yyyy-MM>`, `trend-bar-<yyyy-MM>`, `trend-value`.

- [ ] **Step 1: Write the failing tests.**

| Test | Expected |
| --- | --- |
| Makan 60.000, Transport 30.000, Tagihan 200 | that order; `67%`, `33%`, `<1%`; the total `Rp90.200` on top |
| bar widths | Transport's bar is half of Makan's |
| tapping Makan | opens `Kopi`, `Dapur`, `Tanpa sub-kategori` with amounts and percentages of the month; tapping again closes |
| a category without spending in a sub | not a button |
| an unknown category | `Kategori lain` |
| the trend | six bars, `Jul` to `Des`; heights in proportion, zero has no height; December in `colors.selected`, others in `colors.ink3` |
| `trend-value` | `Desember 2026 · Rp90.200`; after tapping October, `Oktober 2026 · Rp0`; tapping it again, December |
| another month is chosen | the tapped bar is forgotten |
| no spending this month | `Belum ada pengeluaran di Desember 2026.`; the trend stays when another month has spending, and is left out when none has |
| screen reader | `Makan, Rp60.000, 67%`; `Oktober 2026, Rp0`, a button |
| high contrast | the other bars are `colors.ink2` |

- [ ] **Step 2: Run them.** Expected: fail, `ChartView` is not defined.
- [ ] **Step 3: Implement** with plain boxes. All category bars have one colour (`colors.selected` on `colors.well`): their
  length carries the value and the icon carries the category. Thin bars (8 dp), 4 dp rounded at the end only; trend
  bars start at one baseline and are tappable over their full column, at least 48 dp tall.
- [ ] **Step 4: Run** `flutter test`. Expected: all pass.

---

### Task 8: Look at it, write it down, and the cloud

- [ ] **Step 1: Layout tests** for Beranda, both views and the sheet: 320 dp wide, text 200%, dark mode, amounts of
  `Rp999.999.999.999`, 40-character names. Expected: no overflow, no amount cut off (`takeException()` is null; amounts
  scale down or wrap below the name).
- [ ] **Step 2: Look at both views** in light and dark, at 100% and 200%, with sample data on the emulator, without
  touching the user's account. Fix what is wrong, test first where a test can show it.
- [ ] **Step 3: Documents.** `PLAN.md`: §4 (no `fl_chart`), §6 (one function instead of two views; `DS501`, `DS502`),
  Phase 6 checklist. `CLAUDE.md`: structure and the pgTAP list. The spec: the seven choices above.
- [ ] **Step 4: Ask the user** for a yes to apply `budgets_and_reports` to the production project. Before the yes, show
  `supabase db push --dry-run`: only this migration may be listed. Then apply it, compare `supabase migration list`, and
  read the security advisors. Expected: no new warnings. The installed app keeps working: nothing it uses changes.
- [ ] **Step 5: The user tries it** with the real app on the emulator: set a budget, go over it, copy into January 2027,
  delete it again, and compare the totals with Riwayat.

## Final checks

- [ ] `flutter analyze` and `flutter test`; `deno task test` — Expected: no issues; all pass.
- [ ] `git diff` of `pubspec.yaml` is empty; `git status --short` shows no sample script and no `env/dev.json`.
- [ ] `docker ps` cannot connect.
- [ ] Review the whole diff against this plan and the spec, §5 and §7 in particular.
- [ ] Report to the user, with what was not tested. Commit when they ask for it. Then the plan for Part 2.

## Not in this part

CSV export, the release build, budgets for sub-categories, budgets carried over, notifications, and income reports.
