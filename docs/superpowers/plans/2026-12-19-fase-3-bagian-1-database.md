# Phase 3 Part 1: Database Rules Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One new Supabase migration that adds the Phase 3 database rules (primary wallet, opening
balance as of a date, category guards, transaction integrity, atomic create/update RPCs, balances
view, gate helpers), each proven by pgTAP tests, then applied to the cloud project with the user's
permission.

**Architecture:** Structural invariants (line totals, category type, transfer has no lines, primary
wallet, last expense category) live in triggers so no write path can break them. App-path rules that
depend on "new vs. already there" (archived wallet/category) live in the two RPCs, which know the old
row. Balances are computed by a `security_invoker` view, never stored. Every rule the app must explain
to the user raises a stable custom SQLSTATE (table below) that Part 2 maps to Indonesian text.

**Tech Stack:** Supabase local (Postgres 17, `supabase` CLI 3.x via Docker), PL/pgSQL, pgTAP.

**Spec:** `docs/superpowers/specs/2026-12-19-fase-3-pencatatan-manual-design.md` (section 7.1 is this
part).

## Global Constraints

- New migration file only: `supabase/migrations/20261219120000_phase3_manual_recording.sql`. Never
  edit `20261218165430_initial_schema.sql` (already applied to cloud).
- Money is `bigint` rupiah. Any `sum()` of money must be cast back to `bigint` (Postgres returns
  `numeric`).
- Follow the Phase 1 patterns: functions `set search_path = ''` with schema-qualified names; trigger
  functions `revoke all ... from public, anon, authenticated`; callable functions
  `revoke all ... from public, anon` + `grant execute ... to authenticated`; views
  `with (security_invoker = true)`, `revoke all from anon`, `grant select to authenticated`.
- Functions are `security invoker` unless a task says otherwise (RLS already limits them to the
  caller's rows).
- Test runner (once per session): if `docker info` fails, run
  `sudo dockerd > /tmp/claude-0/s/181179176929/scratchpad/dockerd.log 2>&1 &`; then
  `export PATH=/tmp/claude-0/s/181179176929/scratchpad/node_modules/.bin:$PATH` (if `supabase` is
  missing: `cd /tmp/claude-0/s/181179176929/scratchpad && npm i supabase`), then `supabase db start`
  from the repo root.
- Apply migrations locally with `supabase db reset`; run tests with `supabase test db`. Baseline:
  `rls.test.sql` 32 tests pass.
- Deferred constraint triggers only fire at commit, and pgTAP files roll back. A test of a deferred
  rule wraps the write and `set constraints all immediate` in one `throws_ok`/`lives_ok` string.
- Test files use the Phase 1 fixture style: users A `aaaaaaaa-0000-0000-0000-000000000001` and B
  `bbbbbbbb-0000-0000-0000-000000000002` inserted into `auth.users`, `pg_temp.login_as(uuid)` and
  `pg_temp.logout()` helpers copied from `rls.test.sql`, `begin; ... select * from finish(); rollback;`.
- Error messages in English; the app translates by SQLSTATE in Part 2.
- Commit to `claude/zen-bohr-lcm299`; push there and fast-forward `development` at the end of the
  part. Commit messages end with the session attribution lines.

### Error contract (SQLSTATE → meaning)

| Code | Raised when |
| --- | --- |
| `DS101` | An archived wallet is the source/destination of a new transaction, or is newly chosen on edit |
| `DS102` | A signed-in user archives or deletes the primary wallet, or an archived wallet is made primary |
| `DS201` | The last active expense category would stop being one (archive, delete, or type change) |
| `DS202` | An archived category is chosen for a line it was not already on |
| `DS203` | A line's category type differs from its transaction type, or a used category changes type |
| `DS204` | An active sub-category would sit under an archived parent |
| `DS301` | An expense/income has no lines, or Σ line `amount` ≠ `total_amount` (deferred) |
| `DS302` | A transfer has lines |
| `DS303` | A manual line amount or a transfer amount is ≤ 0 |
| `DS304` | An update changes a transaction's `type` |
| `22023` | Malformed RPC arguments (missing field, transfer without destination, lines JSON not an array) |
| `P0002` | RPC target transaction/wallet does not exist for the caller |

## Review Focus

1. Archiving a parent category whose subs are the only other active expense categories must fail with
   `DS201` and leave nothing half-archived. → Task 2 test `archiving the last expense parent with its
   subs fails as a whole`.
2. Editing an old transaction that still uses an archived wallet and an archived category (only the
   note changes) must succeed. → Task 4 test `edit keeps an archived wallet and category`.
3. A transfer timed between the two wallets' `opening_balance_at` counts in one wallet only. → Task 5
   test `transfer counts only where it is after opening_balance_at`.
4. An admin deleting the auth user (no JWT) must cascade through wallets, categories and transactions
   without the new guards blocking it. → Task 5 test `deleting the auth user cascades`.
5. Turning the last active expense category into an income category breaks the gate just like
   archiving it. → Task 2 test `type change of the last expense category is refused`.

---

### Task 1: Wallets — primary wallet, opening balance date, wallet gate

**Files:**
- Create: `supabase/migrations/20261219120000_phase3_manual_recording.sql` (header comment listing
  the error contract, then a `-- Wallets` section)
- Test: `supabase/tests/database/wallets.test.sql`

**Interfaces:**
- Produces: columns `wallets.is_primary boolean not null default false`,
  `wallets.opening_balance_at timestamptz not null default now()`; unique index
  `wallets_one_primary_per_user on wallets (user_id) where is_primary`;
  `public.set_primary_wallet(p_wallet_id uuid) returns void`;
  `public.has_active_wallet() returns boolean`.

- [ ] **Step 1: Write `wallets.test.sql` (fails: columns/functions missing)**

Tests, as A unless stated:
- `has_active_wallet()` is false with no wallets; true after inserting `BCA`.
- First active wallet `BCA` gets `is_primary = true`; second wallet `GoPay` gets `false`.
- `opening_balance_at` defaults to `now()` when omitted; an explicit value is kept.
- `set_primary_wallet(GoPay)` → GoPay primary, BCA not; exactly one primary row.
- `throws_ok` `update wallets set archived = true where id = GoPay` (primary) → `DS102`.
- `throws_ok` `delete from wallets where id = GoPay` (primary, unused) → `DS102`.
- Archive BCA (not primary) lives; `set_primary_wallet(BCA)` → `DS102`; GoPay is still primary
  afterwards (whole call rolled back).
- Direct `update wallets set is_primary = true` on a second wallet while another is primary → `23505`.
- Inserting a wallet with `archived = true, is_primary = true` → `DS102`.
- `set_primary_wallet` with B's wallet id, or a random uuid → `P0002`.
- As B: `has_active_wallet()` is false (A's wallets do not count). B inserts `Lama` with
  `archived = true` as B's first row: it is not primary and the gate stays false. B then inserts
  `Dana`: it becomes B's primary while A keeps GoPay (primary is per user).

- [ ] **Step 2: Run and see it fail**

Run: `supabase db reset && supabase test db`
Expected: `wallets.test.sql` fails (column `is_primary` does not exist); `rls.test.sql` still ok.

- [ ] **Step 3: Implement the wallets section of the migration**

- Add both columns; backfill `opening_balance_at = created_at` for existing rows before setting the
  default and `not null`; mark each user's oldest non-archived wallet primary
  (`distinct on (user_id) ... order by user_id, created_at, id`).
- `wallets_default_primary` BEFORE INSERT trigger: a non-archived row becomes primary when the user has
  no primary yet.
- `wallets_guard` BEFORE INSERT OR UPDATE trigger: `new.is_primary and new.archived` → `DS102`
  (sorts after `wallets_default_primary`, so it sees the defaulted flag).
- `wallets_guard_delete` BEFORE DELETE trigger: `old.is_primary and auth.uid() is not null` → `DS102`
  (an admin/auth-user cascade has no JWT and must pass).
- `set_primary_wallet`: raise `P0002` unless the caller owns the wallet; clear the caller's current
  primary, then set the target (two statements: the partial unique index is not deferrable).
- `has_active_wallet()`: same shape and grants as `has_active_expense_category()`.

- [ ] **Step 4: Run and see it pass**

Run: `supabase db reset && supabase test db`
Expected: `All tests successful.` and `Result: PASS` (rls + wallets).

- [ ] **Step 5: Commit**

```bash
git add supabase/migrations/20261219120000_phase3_manual_recording.sql supabase/tests/database/wallets.test.sql
git commit -m "DB: primary wallet, opening balance date, wallet gate"
```

### Task 2: Categories — last expense category, archive cascade, type changes

**Files:**
- Modify: `supabase/migrations/20261219120000_phase3_manual_recording.sql` (`-- Categories` section)
- Test: `supabase/tests/database/categories.test.sql`

**Interfaces:**
- Produces: triggers `categories_guard` (BEFORE UPDATE), `categories_guard_delete` (BEFORE DELETE),
  `categories_archive_children` (AFTER UPDATE OF archived). No callable functions.

- [ ] **Step 1: Write `categories.test.sql` (fails)**

Fixtures as A: expense parent `Makan` with subs `Kopi`, `Jajan`; income `Gaji`; one wallet; an
expense transaction with one `Kopi` line and an income transaction with one `Gaji` line (inserted
directly, line amount = total).
Tests:
- `archiving the last expense parent with its subs fails as a whole`: archive `Makan` → `DS201`, and
  afterwards `Makan`, `Kopi`, `Jajan` are all still `archived = false`.
- Add expense `Transport`; archive `Makan` lives; `Kopi` and `Jajan` are now archived (cascade);
  `Gaji` untouched.
- Restore `Makan` (`archived = false`) lives; `Kopi` stays archived (no automatic restore).
- `Jajan` is archived and its parent `Makan` active: restoring `Jajan` lives. Archive `Makan` again;
  restoring `Jajan` now → `DS204`; inserting a new active sub under archived `Makan` → `DS204`;
  moving active top-level `Transport` under archived `Makan` (`update ... set parent_id`) → `DS204`.
- Archive `Transport` while `Makan` is archived (it is the last active expense) → `DS201`.
- `type change of the last expense category is refused`: with only `Transport` active, update it to
  `type = 'income'` → `DS201`.
- `delete` of the last active expense category → `DS201`; `delete` of an unused archived category
  lives; `delete` of `Kopi` (used on a line) fails with FK `23503`.
- Changing the type of a used top-level category (`Gaji` → `expense`) → `DS203`. (A sub such as
  `Kopi` would hit Phase 1's `categories_check_parent` first with `23514`.)
- Archiving an income category is never limited (archive `Gaji` lives).
- As B: archiving A's last category affects nothing (RLS: update returns no rows) and B's own first
  expense category is guarded independently.

- [ ] **Step 2: Run and see it fail**

Run: `supabase db reset && supabase test db`
Expected: `categories.test.sql` fails on the first `DS201` expectation.

- [ ] **Step 3: Implement the categories section**

- `categories_guard` (BEFORE UPDATE OF archived, type, parent_id): when `old` is an active expense
  category and `new.archived or new.type <> 'expense'`, raise `DS201` unless another active expense
  category of the same user exists (`id <> new.id`); when `new.type <> old.type` and the category is
  used on any `transaction_lines` row → `DS203`.
- `categories_guard` also (and on INSERT): `not new.archived and new.parent_id is not null` and the
  parent is archived → `DS204`. Use one trigger function for INSERT and UPDATE or two; trigger names
  must sort after Phase 1's `categories_check_parent` and `categories_check_children_type` (triggers
  fire in name order), so Phase 1's `23514`/`42501` checks still win.
- `categories_guard_delete`: same last-expense rule as above, skipped when `auth.uid() is null`.
- `categories_archive_children` (AFTER UPDATE OF archived, top-level row going `false → true`):
  archive its non-archived children in one `update`. The children's own `categories_guard` runs, which
  is what makes the "fails as a whole" test pass.

- [ ] **Step 4: Run and see it pass**

Run: `supabase db reset && supabase test db`
Expected: `All tests successful.`

- [ ] **Step 5: Commit**

```bash
git add supabase/migrations/20261219120000_phase3_manual_recording.sql supabase/tests/database/categories.test.sql
git commit -m "DB: guard last expense category, cascade category archive"
```

### Task 3: Transaction integrity triggers

**Files:**
- Modify: migration (`-- Transaction integrity` section)
- Test: `supabase/tests/database/transactions.test.sql`

**Interfaces:**
- Produces: triggers `transactions_check_rules` (BEFORE INSERT/UPDATE),
  `transaction_lines_check_rules` (BEFORE INSERT/UPDATE), constraint triggers
  `transactions_check_lines_total` and `transaction_lines_check_total` (DEFERRABLE INITIALLY
  DEFERRED), and `public.check_transaction_total(p_transaction_id uuid) returns void` (trigger helper,
  not granted).

- [ ] **Step 1: Write `transactions.test.sql` (fails)**

Direct `insert`/`update` statements as A (the RPCs come in Task 4). Each deferred case is one string:
`insert ...; insert ...; set constraints all immediate`.
- Expense total 30000 with lines 10000 + 20000 → `lives_ok`.
- Expense total 30000 with lines 10000 + 15000 → `DS301`.
- Expense with no lines → `DS301`.
- Valid expense, then `update transaction_lines set amount = 1` on one line → `DS301`; then
  `update transactions set total_amount = 1` on a valid expense → `DS301`.
- Valid expense, then delete one of its two lines → `DS301`; delete the whole transaction → `lives_ok`
  (lines cascade, the deferred check finds no transaction and passes).
- Expense line with an income category → `DS203` (immediate).
- Transfer with a line → `DS302`; transfer with total 0 → `DS303`; transfer total 50000, no lines →
  `lives_ok`.
- `update transactions set type = 'income'` on an expense → `DS304`.
- Moving a line to another transaction (`update ... set transaction_id`) re-checks both transactions:
  both become unbalanced → `DS301`.
- Phase 1 behaviour still holds: `rls.test.sql` passes unchanged.

- [ ] **Step 2: Run and see it fail**

Run: `supabase db reset && supabase test db`
Expected: `transactions.test.sql` fails on the first `DS301` expectation.

- [ ] **Step 3: Implement the integrity section**

- `transactions_check_rules`: transfer with `total_amount <= 0` → `DS303`; on UPDATE,
  `new.type <> old.type` → `DS304`.
- `transaction_lines_check_rules`: load the parent's `type`; transfer → `DS302`; category type ≠
  transaction type → `DS203`. Name it so it fires after Phase 1's `transaction_lines_check_owner`;
  when the parent or category is not visible to the caller (RLS), do nothing: the owner trigger has
  already raised `42501` (`rls.test.sql` relies on that code).
- `check_transaction_total(id)`: no row → return; expense/income needs ≥ 1 line and
  `sum(amount)::bigint = total_amount` else `DS301`; transfer needs 0 lines else `DS302`.
- Constraint triggers call it for `new.id` (transactions), and for `old.transaction_id` and
  `new.transaction_id` (lines, INSERT/UPDATE/DELETE).

- [ ] **Step 4: Run and see it pass**

Run: `supabase db reset && supabase test db`
Expected: `All tests successful.`

- [ ] **Step 5: Commit**

```bash
git add supabase/migrations/20261219120000_phase3_manual_recording.sql supabase/tests/database/transactions.test.sql
git commit -m "DB: transaction totals, line types and transfer rules"
```

### Task 4: Atomic create/update RPCs

**Files:**
- Modify: migration (`-- Transaction RPCs` section)
- Test: `supabase/tests/database/transaction_rpc.test.sql`

**Interfaces:**
- Consumes: Task 1 columns, Task 3 triggers and error codes.
- Produces (both `security invoker`, granted to `authenticated`):

```sql
public.create_transaction_with_lines(
  p_type public.transaction_type,
  p_wallet_id uuid,
  p_occurred_at timestamptz,
  p_lines jsonb default '[]'::jsonb,      -- [{"category_id": uuid, "amount": int, "description": text|null}]
  p_to_wallet_id uuid default null,       -- transfer only
  p_amount bigint default null,           -- transfer only
  p_merchant_or_party text default null,
  p_note text default null
) returns uuid

public.update_transaction_with_lines(
  p_id uuid,
  p_wallet_id uuid,
  p_occurred_at timestamptz,
  p_lines jsonb default '[]'::jsonb,
  p_to_wallet_id uuid default null,
  p_amount bigint default null,
  p_merchant_or_party text default null,
  p_note text default null
) returns void
```

- [ ] **Step 1: Write `transaction_rpc.test.sql` (fails: functions missing)**

Fixtures as A: wallets `BCA` (primary), `GoPay`, `Lama` (archived after use); expense categories
`Makan` (> `Kopi`), `Belanja`; income `Gaji`; an archived expense category `Rokok` that is already on
one old transaction (create the old transaction before archiving `Lama` and `Rokok`). End each
successful case with `set constraints all immediate` inside the same `lives_ok`.
- Create expense on BCA with lines `[{Kopi, 18000, "Kopi susu"}, {Belanja, 25000, "Sabun"}]` → returns
  a uuid; header `total_amount = 43000`, `source = 'manual'`; 2 lines with `line_kind = 'item'`,
  `sort_order` 0 and 1, descriptions kept.
- Description `"  "`, merchant `""` and note `" "` are stored as `null`; surrounding spaces are
  trimmed.
- Create income with `Gaji` → total equals the line.
- Create transfer BCA → GoPay, `p_amount = 50000`, no lines → total 50000, `to_wallet_id` GoPay.
- Errors: expense with `p_lines = '[]'` → `DS301`; line amount 0 → `DS303`; line without
  `category_id` → `22023`; `p_lines` not an array → `22023`; transfer with lines → `DS302`; transfer
  without `p_to_wallet_id` → `22023`; transfer `p_amount = 0` → `DS303`; expense with
  `p_to_wallet_id` → `22023`; expense on `Lama` (archived) → `DS101`; transfer to `Lama` → `DS101`;
  line with `Rokok` (archived) → `DS202`; income line with `Kopi` → `DS203`; another user's wallet →
  `42501`.
- Update: change the expense's wallet BCA → GoPay, its lines and note → header and lines replaced,
  `type` unchanged, `total_amount` recomputed. (Do not assert on `updated_at`: `now()` is fixed inside
  the test transaction.)
- `edit keeps an archived wallet and category`: update the old `Lama`/`Rokok` transaction changing
  only `p_note` (same wallet, same lines) → `lives_ok`.
- Update choosing `Lama` for a transaction that was on BCA → `DS101`; adding a `Rokok` line to a
  transaction that never had it → `DS202`.
- Update of a missing id, or of B's transaction while logged in as A → `P0002`.
- `delete from wallets where id = Lama` (used, archived, not primary) → `23503` (existing FK).
- As B: calling create with A's category on B's wallet → `42501` (Phase 1 owner trigger).

- [ ] **Step 2: Run and see it fail**

Run: `supabase db reset && supabase test db`
Expected: `transaction_rpc.test.sql` fails (function does not exist).

- [ ] **Step 3: Implement both RPCs**

- Shared parsing (a private helper is fine; name it, don't grant it): `p_lines` must be a JSON array;
  each element needs `category_id` (uuid) and integer `amount`; `amount <= 0` → `DS303`; trimmed empty
  `description` → `null`. Lines are inserted in array order with `sort_order` = index,
  `line_kind = 'item'`.
- Expense/income: lines required (`DS301` when empty), `p_to_wallet_id`/`p_amount` must be null
  (`22023`); `total_amount` = Σ line amounts computed by the function.
- Transfer: lines must be empty (`DS302`), `p_to_wallet_id` required (`22023`), `p_amount > 0`
  (`DS303`).
- Create: wallet and destination must not be archived (`DS101`); categories must not be archived
  (`DS202`). A wallet or category the caller cannot see passes these checks and is rejected by the
  Phase 1 owner triggers on insert (`42501`).
- Update: `select ... for update` the caller's row (`P0002` if none); type comes from the row; a
  wallet/destination may be archived only if unchanged; a category may be archived only if it is
  already on that transaction's current lines; then update the header, delete the old lines, insert
  the new ones.

- [ ] **Step 4: Run and see it pass**

Run: `supabase db reset && supabase test db`
Expected: `All tests successful.`

- [ ] **Step 5: Commit**

```bash
git add supabase/migrations/20261219120000_phase3_manual_recording.sql supabase/tests/database/transaction_rpc.test.sql
git commit -m "DB: atomic create/update transaction RPCs"
```

### Task 5: Balances view and monthly expense total

**Files:**
- Modify: migration (`-- Read model` section)
- Test: `supabase/tests/database/balances.test.sql`

**Interfaces:**
- Produces: view `public.v_wallet_balances` with columns `wallet_id uuid, name text,
  kind public.wallet_kind, is_primary boolean, archived boolean, opening_balance bigint,
  opening_balance_at timestamptz, balance bigint`; function
  `public.expense_total_between(p_from timestamptz, p_to timestamptz) returns bigint` (half-open
  `[p_from, p_to)`, `0` when none).

- [ ] **Step 1: Write `balances.test.sql` (fails)**

Fixtures as A, all through the Task 4 RPC: `BCA` opening 1,000,000 at `2026-12-19 10:00+07`, `GoPay`
opening 100,000 at `2026-12-19 12:00+07`, `Tunai` opening 0 at `2026-12-01 00:00+07`.
- Expense 43,000 on BCA at `2026-12-19 11:00+07` → BCA balance 957,000.
- Expense 20,000 on BCA at `2026-12-10 09:00+07` (before BCA's opening) → BCA still 957,000;
  `expense_total_between('2026-12-01+07','2027-01-01+07') = 63000`.
- Income 5,000,000 on BCA at `2026-12-19 13:00+07` → BCA 5,957,000.
- `transfer counts only where it is after opening_balance_at`: transfer 50,000 BCA → GoPay at
  `2026-12-19 11:30+07` → BCA 5,907,000, GoPay still 100,000.
- Update the 43,000 expense's wallet to `Tunai` → BCA 5,950,000, Tunai −43,000.
- Delete the 5,000,000 income → BCA 950,000.
- Future-dated expense 7,000 on GoPay at `2027-01-05 09:00+07` → GoPay 93,000;
  `expense_total_between('2027-01-01+07','2027-02-01+07') = 7000`.
- Expense 1,000 on Tunai at `2026-11-30 23:59+07` → December total still 63,000, November total
  1,000, Tunai unchanged (before its opening).
- December total stays 63,000 after the income and the transfer (both ignored).
- Archive GoPay → it still appears in `v_wallet_balances` with `archived = true` and balance 93,000.
- `pg_typeof(balance)` is `bigint`.
- As B: `v_wallet_balances` and `expense_total_between` return only B's data (empty / 0).
- `deleting the auth user cascades`: `pg_temp.logout()`, then `delete from auth.users where id = A` →
  `lives_ok` with `set constraints all immediate`; A's wallets, categories, transactions are gone.

- [ ] **Step 2: Run and see it fail**

Run: `supabase db reset && supabase test db`
Expected: `balances.test.sql` fails (relation `v_wallet_balances` does not exist).

- [ ] **Step 3: Implement the read model**

`balance = opening_balance + Σ effect`, over transactions with `occurred_at >= opening_balance_at` of
**that** wallet: income on `wallet_id` +total, expense on `wallet_id` −total, transfer −total on
`wallet_id` and +total on `to_wallet_id`; cast to `bigint`. Grants per Global Constraints.

- [ ] **Step 4: Run and see it pass**

Run: `supabase db reset && supabase test db`
Expected: `All tests successful.` (6 files).

- [ ] **Step 5: Commit**

```bash
git add supabase/migrations/20261219120000_phase3_manual_recording.sql supabase/tests/database/balances.test.sql
git commit -m "DB: wallet balances view and monthly expense total"
```

### Task 6: Document, push, and apply to the cloud

**Files:**
- Modify: `PLAN.md` §6 (new columns, rules, error contract table; mark "(ditambahkan 2026-12-19)")
- Modify: `CLAUDE.md` "Perintah" (how to start local Supabase here: Docker + CLI; test command)

- [ ] **Step 1: Full check**

Run: `supabase db reset && supabase test db && deno task test`
Expected: `All tests successful.` for 6 pgTAP files; Deno `82 passed`.

- [ ] **Step 2: Docs, commit, push**

Update the two docs, commit `"Docs: Phase 3 database rules and error codes"`, push
`claude/zen-bohr-lcm299`, check `git merge-base --is-ancestor origin/development HEAD`, then
`git push origin HEAD:development`.

- [ ] **Step 3: STOP — ask the user for permission to apply the migration to the cloud project
  `danasense` (`garqbvufnqrkafldkpde`)**

Say what changes there (new columns, triggers, functions, view; existing rows get
`opening_balance_at = created_at` and one primary wallet each) and that it cannot be undone by editing
the file, only by a new migration.

- [ ] **Step 4: Apply and match versions (only after a yes)**

Apply with the Supabase MCP `apply_migration` (name `phase3_manual_recording`, query = the file's
content). Then `list_migrations`: if the recorded version differs from `20261219120000`, `git mv` the
file to `<recorded_version>_phase3_manual_recording.sql`, re-run Step 1, commit
`"Match Phase 3 migration version to cloud"`, push both branches. Run the Supabase MCP `get_advisors`
(security) and report any new finding.
