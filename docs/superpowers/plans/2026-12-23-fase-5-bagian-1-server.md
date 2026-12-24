# Phase 5 Part 1: BCA and QRIS Proofs, Server Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The server reads BCA transfer proofs and QRIS proofs, hides the recipient's account number, recognises
a proof that is already recorded, and saves a proof with its admin fee in one step that is safe to repeat.

**Architecture:** The Edge Function keeps its shape. `mask.ts` is a new pure step between `normalizeDraft` and
everything that stores or sends the draft. The duplicate rules stay in `validate.ts`; `store.ts` gets one more
query. Saving is one new Postgres function on top of `create_transaction_with_lines`. The admin fee is a second
expense that points to its transfer, so the database itself keeps the two together.

**Tech Stack:** Deno 2.9, `npm:@supabase/supabase-js@2.121.0`, Postgres 17, PL/pgSQL, pgTAP, Groq
`qwen/qwen3.8-27b`. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-23-fase-5-bukti-bca-qris-design.md` (§8, §10, §12, §13 item 1, §14).
Part 2 (the app) is `2026-12-23-fase-5-bagian-2-aplikasi.md`.

## Global Constraints

- One new migration file. Never edit a migration that is already applied. Functions: `security invoker` (owner
  triggers stay `security definer`), `set search_path = ''`, schema-qualified names, `revoke all … from public,
  anon`, `grant execute … to authenticated`.
- Money is integer rupiah: `bigint` in Postgres, whole `number` in TypeScript.
- A full account number is never stored, sent to the app or logged. The masked form is `••••` (four U+2022) and
  the last 4 digits.
- Logs hold result codes, duration and token counts only. The Edge Function uses no secret or service-role key.
- The daily limit, gates, timeouts and error codes of Phase 4 do not change.
- Changing `prompt.ts` means a new `PROMPT_VERSION` and a new eval of the whole dataset, receipts included.
- Real proofs stay in `tools/eval/dataset/`, which is git-ignored. Their contents never go into the repo, a test,
  a log or a report.
- The agent never asks for, sees or types an API key.
- Docker runs only with the user's permission, only for the pgTAP steps, and is switched off after them.
- Nothing goes to the cloud before Task 6, and each step there needs the user's yes.
- No commits while working: the user says when to commit. Work on branch `development`.

## Review Focus

1. The account number is also printed inside the name or the note, with spaces or dashes: it must be masked there
   too. → Task 3 `the account number is hidden wherever it is written`.
2. The first save arrives but its reply is lost; the user switches to Pindah dana, removes the fee and saves
   again: one transfer, no leftover expense or fee. → Task 5, row 9 to 11.
3. The same transfer is read as `bca_transfer` once and as `qris_payment` the next time: still refused. → Task 5,
   row 16.
4. A QRIS app prints a short number that comes back on another payment: the user is warned and can still save it
   after clearing the number. → Task 4 `the same number with another amount is only a warning`, Task 5 row 19.
5. The user deletes a transfer in Riwayat and scans the proof again: the old fee must be gone, or it would count
   twice. → Task 5, row 38 and 39.

## File Structure

```
supabase/
  migrations/<timestamp>_transfer_proofs.sql     new (made with `supabase migration new transfer_proofs`)
  tests/database/proof_rpc.test.sql              new
  functions/extract-document/
    mask.ts, mask_test.ts                        new: hides the account number
    normalize.ts                                 + referenceKey; year rule only if Task 2 needs it
    validate.ts                                  duplicate rules, ALREADY_RECORDED
    store.ts                                     paymentsNear, totalsWithReference
    handler.ts                                   masks, asks both duplicate questions
tools/eval/metrics.ts, report.ts, README.md      + admin_fee
```

---

### Task 1: The eval scores the admin fee

**Files:**
- Modify: `tools/eval/metrics.ts`, `tools/eval/report.ts`, `tools/eval/README.md`
- Test: `tools/eval/metrics_test.ts`, `tools/eval/report_test.ts`

**Interfaces:**
- Produces: `GroundTruth.admin_fee?: number` ("Transfers only; left out when unknown."),
  `DocScore.admin_fee: boolean | null`, `Summary.admin_fee: FieldRate`.

- [ ] **Step 1: Ask the user for the real proofs** (Task 2 step 1), so they can collect them during Tasks 3 to 5.
- [ ] **Step 2: Write the failing tests:** `scoreDocument` with truth `admin_fee: 2500` gives `true` for a draft
  with 2500 and `false` for 0; without the field `null`; with `draft === null` and truth 2500 `false`.
  `checkGroundTruth` accepts a missing `admin_fee` and rejects `"2500"` and `-1` with `admin_fee must be a whole
  number, 0 or more`. `formatReport` has the column `Biaya admin` between `No. ref` and `Error`.
- [ ] **Step 3: Run** `deno task test`. Expected: the new tests FAIL.
- [ ] **Step 4: Implement**, and add `admin_fee` to the field table in `README.md`.
- [ ] **Step 5: Run** `deno task test && deno task check`. Expected: PASS.

---

### Task 2: Real proofs (needs the user)

Can start as soon as the files are there. Tasks 3 to 5 do not wait for it; Task 6 does.

- [ ] **Step 1: The user puts the images** in `tools/eval/dataset/`: at least 4 m-BCA, 3 myBCA and 3 QRIS, one of
  them with an admin fee. File names without spaces, such as `bca-mbca-001.png`. Tell them first that the agent
  looks at the images and that the eval sends them to Groq.
- [ ] **Step 2: Draft the ground truth** `<name>.json` per image, `"verified": false`, with `admin_fee` for every
  transfer. Add `admin_fee` to the five synthetic `syn-t*.json` files as well (drawn on the image).
- [ ] **Step 3: The user checks** each file against its image. Only then `"verified": true`.
- [ ] **Step 4: The user runs the eval** in the Terminal panel, with the key typed into a silent prompt:
  `deno task eval -- --models groq/qwen/qwen3.8-27b:none`. The agent reads the summary, not the key.
- [ ] **Step 5: Judge.** Goal: for every transfer and QRIS proof the document type, amount, admin fee, date and
  reference number are right. Receipts stay at least as good as in `RESULTS.md` (total 100%, F1 98,6%).
- [ ] **Step 6: Only when a proof is misread:** find the rule that is missing, change `prompt.ts`, raise
  `PROMPT_VERSION` to `<date>.<n>`, and repeat step 4 for the whole dataset. Never tune for one image.
- [ ] **Step 7: Only when a real m-BCA proof has no printed year:** the prompt says `Jika tahun tidak tercetak,
  tulis 0000 sebagai tahun.`, and `normalizeDraft(raw: unknown, now: Date = new Date())` turns year `0000` into the
  latest year that does not put the date more than 5 minutes after `now`. Test first, in `normalize_test.ts`:

| `occurred_at` | `now` | Result |
| --- | --- | --- |
| `0000-12-23T12:40:00` | `2026-12-23T05:45:00Z` | `2026-12-23T12:40:00+07:00` |
| `0000-12-31T23:50:00` | `2027-01-01T01:00:00Z` | `2026-12-31T23:50:00+07:00` |
| `0000-02-29T10:00:00` | `2026-12-23T05:45:00Z` | `2024-02-29T10:00:00+07:00` |
| `2026-12-23T12:40:00` | any | unchanged |

- [ ] **Step 8: Write the outcome** into `tools/eval/RESULTS.md`: counts per type and field, no contents. Say that
  KlikBCA was tested with one synthetic image only.

---

### Task 3: Hide the account number

**Files:**
- Create: `supabase/functions/extract-document/mask.ts`, `mask_test.ts`
- Modify: `handler.ts`
- Test: `mask_test.ts`, `handler_test.ts`

**Interfaces:**
- Produces: `export function maskAccount(draft: Draft): Draft` ("Decision D6: only the last 4 digits of the
  recipient's account are kept."). Used in `handler.ts` as `maskAccount(normalizeDraft(answer.raw))`, before the
  duplicate check, saving and answering.

- [ ] **Step 1: Write the failing tests.** `the account number is hidden wherever it is written`:

| `to_account` | Other field | Becomes |
| --- | --- | --- |
| `1234567890` | `note`: `bayar kos 1234567890` | `••••7890`; `bayar kos ••••7890` |
| `123-456 7890` | `merchant_or_party`: `1234567890 BUDI` | `••••7890`; `••••7890 BUDI` |
| `1234567890` | `to_name`: `BUDI 1234 567 890` | `••••7890`; `BUDI ••••7890` |
| `1234567890` | `note`: `inv 912345678901` | `••••7890`; unchanged, it is part of a longer number |
| `****7890` | `note`: `kamar 7890` | `••••7890`; unchanged, 4 digits or fewer are not searched for |
| `BUDI` | – | `null`, not an account number |
| `null` | any | the draft is equal to the input |

  `reference_no` is never changed. In `handler_test.ts`, `a full account number leaves the function nowhere`: a BCA
  answer with `to_account` `1234567890`, also in the note; `JSON.stringify([r.body, r.saved, r.logs])` does not
  contain `1234567890` and `r.body.draft` equals `r.saved[0].raw_json`.

- [ ] **Step 2: Run** `deno task test`. Expected: FAIL, `Module not found … mask.ts`.
- [ ] **Step 3: Implement.** Between the digits of the searched number, spaces, dots and dashes are allowed; no
  digit may stand directly before or after it.
- [ ] **Step 4: Run** `deno task test && deno task check`. Expected: PASS.

---

### Task 4: Recognise a proof that is already recorded

**Files:**
- Modify: `validate.ts`, `store.ts`, `handler.ts`, `normalize.ts`
- Test: `validate_test.ts`, `store_test.ts`, `handler_test.ts`, `normalize_test.ts`

**Interfaces:**
- Produces:

```ts
// normalize.ts
/** How a reference number is stored and compared: without spaces. Null when nothing is left. */
export function referenceKey(reference: string | null): string | null;

// validate.ts: WarningCode gets "ALREADY_RECORDED"
export interface RecentTransaction {
  total: number;
  /** ISO 8601 with offset. */
  occurred_at: string;
}
export interface ValidationContext {
  now: Date;
  /** Amounts of the user's transactions with the draft's reference number. */
  sameReferenceTotals?: number[];
  /** The user's expenses and transfers around the draft's time. */
  recentTransactions?: RecentTransaction[];
}

// store.ts: replaces expensesNear
/** Expenses and transfers of exactly `total`, at most DUPLICATE_WINDOW_MS from `at`. */
paymentsNear(at: Date, total: number): Promise<RecentTransaction[]>;
/** Amounts of the transactions with this `referenceKey`. */
totalsWithReference(key: string): Promise<number[]>;
```

- [ ] **Step 1: Write the failing tests for `validate.ts`.** They replace the two `POSSIBLE_DUPLICATE` tests:

| Test | Context | Warnings |
| --- | --- | --- |
| the same number and amount is already recorded | totals `[150000]`, also a near payment of 150000 | `["ALREADY_RECORDED"]` only |
| the same number with another amount is only a warning | totals `[99000]` | `["POSSIBLE_DUPLICATE"]` |
| an unknown number | totals `[]` | `[]` |
| the same amount 4 minutes later, another shop name | near `21450`, `17:42` | `["POSSIBLE_DUPLICATE"]` |
| the same amount 6 minutes later | near `21450`, `17:44` | `[]` |
| a draft without an amount | totals `[150000]` | `["POSSIBLE_DUPLICATE"]` |

- [ ] **Step 2: Write the failing tests for the rest.** `referenceKey`: `" 2612 2312 40 "` → `"2612231240"`, `"  "`
  → `null`, `null` → `null`. Store: `paymentsNear` sends `type=in.(expense,transfer)`, both ends of the window and
  makes one request when the database is down; `totalsWithReference("R1")` sends `GET /rest/v1/transactions` with
  `reference_no=eq.R1` and maps `[{"total_amount": 150000}]` to `[150000]`, also without retry. Handler:

| Test | Expected |
| --- | --- |
| a BCA proof asks for its number without spaces | `totalsWithReference` got `2612231240` |
| a receipt never asks for its number | `totalsWithReference` not called |
| a proof without a number | not called; 200 |
| already recorded is an answer, not an error | 200, `warnings` has `ALREADY_RECORDED`, the read is saved |
| one duplicate check fails | 200, the other check still counts, log `cause` `db_57014` |

- [ ] **Step 3: Run** `deno task test`. Expected: the new tests FAIL.
- [ ] **Step 4: Implement.** Both questions run at the same time, and each may fail on its own.
- [ ] **Step 5: Run** `deno task test && deno task check && deno fmt --check supabase/functions tools/eval`.
  Expected: PASS, no formatting changes.

---

### Task 5: Migration and `save_proof_transaction`

**Files:**
- Create: `supabase/migrations/<timestamp>_transfer_proofs.sql`
- Test: `supabase/tests/database/proof_rpc.test.sql`

**Interfaces:**
- Consumes: `public.create_transaction_with_lines(p_type, p_wallet_id, p_occurred_at, p_lines, p_to_wallet_id,
  p_amount, p_merchant_or_party, p_note, p_id) returns uuid`, `public.assert_same_owner(p_table, p_id, p_user_id)`.
- Produces:
  - `transactions.related_transaction_id uuid references public.transactions(id) on delete cascade`, indexed. Set
    only on an admin fee; it names the transfer.
  - `public.user_settings(user_id uuid primary key default auth.uid(), admin_fee_category_id uuid references
    public.categories(id) on delete set null, updated_at timestamptz)`. RLS like the other tables, `select`,
    `insert` and `update` for `authenticated`, nothing for `anon`.
  - No parameter has a default; the app always sends all fourteen:

```sql
public.save_proof_transaction(
  p_id uuid, p_extraction_id uuid,
  p_type public.transaction_type,      -- expense or transfer
  p_wallet_id uuid,
  p_to_wallet_id uuid,                 -- transfer only
  p_category_id uuid,                  -- expense only
  p_occurred_at timestamptz,
  p_amount bigint,                     -- without the fee
  p_merchant_or_party text, p_note text, p_reference_no text,
  p_fee_amount bigint,                 -- 0 for none
  p_fee_category_id uuid,
  p_final jsonb
) returns uuid
```

- [ ] **Step 1: Ask the user to allow Docker**, then `supabase db start`.

- [ ] **Step 2: Write the failing test** `proof_rpc.test.sql`, `select plan(46)`. Fixtures as in
  `receipt_rpc.test.sql`: users A and B. A has wallets BCA (opening balance 1.000.000, dated 2026-12-01) and GoPay
  (0, same date), expense categories Makan, Biaya bank, Denda, an unused Kosong and the archived Rokok, one manual
  expense, and scans: BCA proofs 1, 2 and 5, QRIS proof 3, receipt 4, BCA proof 6 only for saves that must fail, and
BCA proofs 7 and 8 for deleting. B has BCA proof 1, a category and a transaction.

| # | Assertion |
| --- | --- |
| 1 | `lives_ok`: proof 1 as expense, 250000 Makan, party ` Budi Santoso `, reference `2612 2312 40`, fee 2500 Biaya bank |
| 2 | main: `expense/bca_transfer/250000/Budi Santoso/2612231240/<proof 1>`, no related transaction |
| 3 | main has one line: Makan, 250000 |
| 4 | fee: `expense/bca_transfer/2500/Biaya admin transfer`, no reference, related = main, same scan, wallet and time |
| 5 | fee has one line: Biaya bank, 2500 |
| 6 | `user_settings.admin_fee_category_id` = Biaya bank |
| 7 | scan 1 is `saved` with `final_json`, and `raw_json` is unchanged |
| 8 | balance of BCA = 747500 |
| 9 | `lives_ok`: same `p_id`, now a transfer to GoPay, fee 0 |
| 10 | scan 1 has exactly one transaction: `transfer`, to GoPay, no lines |
| 11 | balances: BCA 750000, GoPay 250000 |
| 12 | `lives_ok`: same `p_id` again, expense, fee 3000 Denda |
| 13 | one fee of 3000, and the setting is now Denda |
| 14 | `lives_ok`: QRIS proof 3, 35000, reference `QR1`, fee 0 |
| 15 | it is `expense/qris/35000/QR1`, and the setting is still Denda |
| 16 | proof 2 with reference `QR1` (the other document type) → `23505` |
| 17 | proof 2 with reference `26122312 40` → `23505` |
| 18 | scan 2 is still `draft` without `final_json`, and has no transaction |
| 19 | `lives_ok`: proofs 2 and 5 both without a reference (`''` and null) |
| 20 | proof 1 under another `p_id` → `23505` |
| 21 | proof 5 with the `p_id` of the manual expense → `23505`, which stays as it was |
| 22 | unknown scan → `P0002` |
| 23 | B's scan as A → `P0002` |
| 24 | receipt 4 → `22023` |
| 25 | QRIS as a transfer → `22023` |
| 26 | QRIS with a fee → `22023` |
| 27 | fee 2500 without a category → `22023` |
| 28 | … and the transfer itself is not recorded either |
| 29 | fee with the archived Rokok → `DS202` |
| 30 | transfer without a destination → `22023` |
| 31 | transfer to the same wallet → `23514` |
| 32 | amount 0 → `DS303` |
| 33 | fee −1, and fee null → `22023` |
| 34 | `p_id` null → `22023` |
| 35 | `p_final` null, and `p_final` an array → `22023` |
| 36 | `p_type` income → `22023` |
| 37 | deleting a fee keeps its transfer |
| 38 | deleting a transfer deletes its fee and the lines of both |
| 39 | `lives_ok`: a new scan of that proof can be saved with the same reference |
| 40 | pointing `related_transaction_id` at B's transaction → `42501` |
| 41 | B's category in A's settings → `42501` |
| 42 | B sees no settings of A |
| 43 | deleting the category Kosong while it is the setting: the row stays, the category is null |
| 44 | `anon` may not execute the function |
| 45 | `anon` may not read `user_settings` |
| 46 | B's scan is still `draft` |

  Rows 33 and 35 check both cases in one assertion.

- [ ] **Step 3: Run** `supabase test db`. Expected: `proof_rpc.test.sql` fails; the other files pass (213 tests).

- [ ] **Step 4: Write the migration**, with a header in the style of `20261223071937` that lists the error codes of
  spec §8.3. Contents, in order:
  1. The column, its index, and a check that a row does not point to itself.
  2. `create or replace function public.transactions_check_owner()`: as before, plus
     `assert_same_owner('transactions', new.related_transaction_id, new.user_id)`.
  3. `create unique index transactions_proof_extraction_key on public.transactions (extraction_id) where source in
     ('bca_transfer', 'qris') and related_transaction_id is null`.
  4. `user_settings`, its owner trigger, policies, grants and an index on the category.
  5. `save_proof_transaction`, in this order:
     1. Check `p_id`, `p_final` (an object), `p_type` and `p_fee_amount` (0 or more) → `22023`.
     2. Mark the caller's scan as saved, returning its `doc_type`; not found → `P0002`. First on purpose: the row
        lock makes two saves of one proof wait for each other.
     3. Not a proof, or QRIS with a transfer or a fee → `22023`.
     4. `p_id` belongs to a transaction of another scan → `23505`.
     5. Another transaction of the caller has the reference without spaces → `23505`.
     6. Delete the transaction `p_id`, if there is one; its fee goes with it. Deleting instead of updating is what
        allows another type on the second try (`DS304`).
     7. Record the main transaction through `create_transaction_with_lines`, then set `source` (`bca_transfer` or
        `qris`), `extraction_id` and `reference_no`.
     8. With a fee: record it the same way as `Biaya admin transfer`, set `source`, `extraction_id` and
        `related_transaction_id`, and upsert `user_settings`.
  6. Mask the account numbers of older proofs: for scans of type `bca_transfer` whose `transfer.to_account` holds
     more than 4 digits, replace that exact text in the account, the names and the note by `••••` and its last 4
     digits. Not in the whole JSON text: that breaks an amount with the same digits.

- [ ] **Step 5: Run** `supabase db reset --local && supabase test db`. Expected: `Files=8, Tests=259`, `Result: PASS`.

- [ ] **Step 6: Test the masking of old rows:** `supabase db reset --version 20261223071937`; insert a user and
  three scans (a proof with `"to_account": "1234567890"` that is also in the note, a proof with `"7890"`, a
  receipt); `supabase migration up`; read them back. Expected: `••••7890` twice in the first, the other two
  unchanged.

- [ ] **Step 7: Switch off** the local database (`supabase stop`) and Docker. Expected: `docker info` fails.

---

### Task 6: Cloud, one permission at a time

- [ ] **Step 1: Ask permission to deploy the function** `extract-document` to `danasense`, `verify_jwt` on, all
  source files including `mask.ts` and no test file. First, so that no proof is stored unmasked after step 2. The app
  that is installed now keeps working: it still answers that proofs are not supported.
- [ ] **Step 2: Ask permission to apply the migration.** Compare `list_migrations`, rename the local file if the
  cloud recorded another version, then `get_advisors` (security). Expected: nothing new.
- [ ] **Step 3: Check:** a POST without a login answers `401`; a query that only counts shows 0 scans whose
  `transfer.to_account` still has 5 digits in a row.
- [ ] **Step 4: Update the documents:** `PLAN.md` §6 (column, table, RPC), §8 (warnings, masking) and the Phase 5
  checklist; `CLAUDE.md` (function files, pgTAP list).

## Final checks

- [ ] `deno task test`, `deno task check` — Expected: all pass.
- [ ] `supabase test db` passed in Task 5 with `Tests=259`; run it again (Docker, with permission) only if the
  migration changed after that.
- [ ] `git status --short` shows no file from `tools/eval/dataset/` or `tools/eval/out/`, and `git grep -nE
  "gsk_[A-Za-z0-9]{20}|sb_secret_" -- supabase tools app docs` finds no key.
- [ ] Docker is off.
- [ ] Review the whole diff against this plan and spec §8.
- [ ] Report to the user, then start Part 2. Commit when they ask for it.

## Not in this part

Any app code, the share menu, the status of a QRIS payment, proofs of other banks, and PDF files.
