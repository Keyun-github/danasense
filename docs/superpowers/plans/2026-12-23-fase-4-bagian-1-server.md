# Phase 4 Part 1: Receipt Scan Server Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An Edge Function that turns a receipt photo into an editable draft, and a database function that
saves the corrected receipt as one expense, both safe to repeat and both proven by tests.

**Architecture:** `handler.ts` holds all rules of the Edge Function and gets everything it touches (login,
database, AI, clock, log) passed in, so it is tested offline. `store.ts` is the only file that queries the
database, always as the signed-in user. `index.ts` only connects the two. Saving goes through one new
Postgres function on top of the existing `create_transaction_with_lines`.

**Tech Stack:** Deno 2.9, `npm:@supabase/server@1.10.0`, `npm:@supabase/supabase-js@2.121.0`, Postgres 17,
PL/pgSQL, pgTAP, Groq `qwen/qwen3.8-27b`.

**Spec:** `docs/superpowers/specs/2026-12-23-fase-4-scan-struk-design.md` (§8, §12, §13 item 1, §14 item 3).
Part 2 (the app) is `2026-12-23-fase-4-bagian-2-aplikasi.md`.

## Global Constraints

- One new migration file. Never edit a migration that is already applied. Functions: `security invoker`,
  `set search_path = ''`, schema-qualified names, `revoke all … from public, anon`, `grant execute … to
  authenticated`.
- Money is integer rupiah: `bigint` in Postgres, whole `number` in TypeScript.
- The Edge Function never uses a secret or service-role key. It uses `verifyAuth` and
  `createContextClient` from `@supabase/server/core`; `withSupabase` and `createSupabaseContext` also build
  an admin client, so they are not used.
- Never in a log, an error body or a file: the image, receipt text, an API key, an error *message* from the
  AI. Log only result codes, duration and token counts.
- Function limits: 20 s per AI attempt, at most 1 retry, at most 10 s wait before it. `tools/eval` keeps its
  own (60 s, 2 retries, 90 s).
- 30 successful reads per user per day in WIB (UTC+7). Image at most 4 MB (4 × 1024 × 1024 bytes decoded),
  `image/jpeg`, `image/png` or `image/webp`.
- Default model `groq/qwen/qwen3.8-27b:none`; the secret `EXTRACT_MODEL` overrides it.
- Files that are deployed use full `npm:` specifiers with exact versions, so no import map is needed.
- Docker runs only with the user's permission, only for the pgTAP steps, and is switched off after them.
- Nothing goes to the cloud before Task 7, and each step there needs the user's yes.
- No commits while working: the user says when to commit. Work on branch `development`.

### Answers of the function

`200` → `{ "extraction_id": string, "draft": Draft, "warnings": string[] }`. Every error → `{ "code": string }`:

| Status | Code | When |
| --- | --- | --- |
| 401 | `UNAUTHORIZED` | no valid user session |
| 400 | `BAD_REQUEST` | not POST, not JSON, wrong `mime_type` or `doc_type_hint`, empty or invalid base64 |
| 413 | `IMAGE_TOO_LARGE` | image over 4 MB, or `Content-Length` over 6 MB |
| 403 | `NO_WALLET` / `NO_CATEGORY` | no active wallet / no active expense category |
| 429 | `DAILY_LIMIT` | 30 reads today |
| 503 | `AI_BUSY` | AI: network, timeout, 429, 5xx |
| 503 | `AI_QUOTA` | AI: `ExtractError.kind` is `quota` |
| 502 | `AI_FAILED` | AI: `kind` is `output`, or HTTP 400, 413, 422 |
| 500 | `INTERNAL` | anything else: database error, missing key, bad `EXTRACT_MODEL`, AI HTTP 401/403/404 |

They are checked in this order: login, input, gate, daily limit, AI.

## Review Focus

1. Groq rejects its own output and echoes the receipt text in the error body (`failed_generation`): the text
   must reach neither the log nor the answer. → Task 4 `an AI error body is never logged or returned`.
2. Several receipts in a row hit the per-minute limit and Groq asks for a 19.5 s wait: answer `AI_BUSY` at
   once, not after a useless 10 s wait. → Task 2 `a wait longer than the limit is not started`.
3. A scan just after midnight in Jakarta (17.00 UTC) starts a new day of 30. → Task 4 `the day starts at
   00.00 WIB`.
4. A photo without a readable date or total still gives a draft; the duplicate check is skipped. → Task 4
   `no date or total: no duplicate check, still a draft`.
5. The save reply is lost, the user changes an amount and saves again with the same id: one transaction,
   with the new values. → Task 1 `saving again changes the same transaction`.

## File Structure

```
supabase/
  migrations/20261223071937_receipt_scan.sql        new: final_json, save_receipt_transaction
  tests/database/receipt_rpc.test.sql               new
  config.jsonc                                      + functions.extract-document
  functions/extract-document/
    provider.ts, groq.ts, gemini.ts                 + maxRetryWaitMs
    extract.ts                                      default model
    store.ts            new: database access as the user
    handler.ts          new: rules, answers, logging
    index.ts            new: connects login, store, secrets
    store_test.ts, handler_test.ts                  new
tools/eval/score_scans.ts, score_scans_test.ts      new: accuracy from saved scans (D7)
deno.json                                           + task score-scans
```

---

### Task 1: Migration and `save_receipt_transaction`

**Files:**
- Create: `supabase/migrations/20261223071937_receipt_scan.sql`
- Test: `supabase/tests/database/receipt_rpc.test.sql`

**Interfaces:**
- Consumes: `public.create_transaction_with_lines(p_type, p_wallet_id, p_occurred_at, p_lines, p_to_wallet_id,
  p_amount, p_merchant_or_party, p_note, p_id) returns uuid`.
- Produces: `extractions.final_json jsonb` (nullable) and
  `public.save_receipt_transaction(p_id uuid, p_extraction_id uuid, p_wallet_id uuid, p_occurred_at
  timestamptz, p_lines jsonb, p_merchant_or_party text, p_note text, p_final jsonb) returns uuid`. No
  parameter has a default: the app always sends all eight.

- [ ] **Step 1: Ask the user to allow Docker**, then `supabase db start`.

- [ ] **Step 2: Write the failing test** `receipt_rpc.test.sql`, `select plan(19)`. Fixtures as in
  `transaction_rpc.test.sql` (users A and B, `pg_temp.login_as`, one wallet and category for B, `BCA`,
  `Makan`, `Belanja` and an archived `Rokok` for A). Extra fixtures: A's extractions `ae…01`, `ae…02` and B's
  `be…01`, all `('receipt', 'test-model', '{"total": 92000}')`. The first save, used by several assertions:

```sql
select lives_ok($$
  set constraints all deferred;
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000001', 'ae000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-00000000000a', '2026-12-23 12:40+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 56646, "description": "Nasi ayam"},
      {"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 36254, "description": "Shampo"}]',
    ' Warung Sari ', null, '{"total": 92900, "accepted_difference": 900}');
  set constraints all immediate
$$, 'saves a receipt');
```

  The other assertions, one each:

| Test | Assertion |
| --- | --- |
| transaction values | `type/source/total_amount/merchant_or_party/extraction_id` = `expense/receipt/92900/Warung Sari/ae…01` |
| no reference number | `reference_no is null` |
| lines | `string_agg(description \|\| ':' \|\| amount, ',' order by sort_order)` = `Nasi ayam:56646,Shampo:36254` |
| plain lines | no line has `qty`, `unit_price`, or a `line_kind` other than `item` |
| extraction is saved | `status` = `saved`, `final_json ->> 'accepted_difference'` = `900`, `raw_json ->> 'total'` = `92000` |
| saving again changes the same transaction | `lives_ok`: same `p_id`, one line of 90000, `p_final` total 90000 |
| … still one transaction | `count(*)` for `ae…01` = 1, `total_amount` = 90000, `source` = `receipt` |
| … and the latest final values | `final_json ->> 'total'` = `90000` |
| edit form keeps the origin | after `update_transaction_with_lines` on it: `source` and `extraction_id` unchanged |
| unknown extraction | `throws_ok` `P0002` |
| another user's extraction | `throws_ok` `P0002` for `be…01` as A |
| … stays untouched | as B: `be…01` has `status` = `draft`, `final_json is null` |
| archived category | `throws_ok` `DS202` for `ae…02` with a `Rokok` line |
| … leaves nothing behind | `ae…02` is `draft`, and no transaction has that `p_id` |
| `p_final` null | `throws_ok` `22023` |
| `p_final` an array | `throws_ok` `22023` |
| `p_id` null | `throws_ok` `22023` |
| anon | `not has_function_privilege('anon', 'public.save_receipt_transaction(uuid,uuid,uuid,timestamptz,jsonb,text,text,jsonb)', 'execute')` |

- [ ] **Step 3: Run** `supabase test db`. Expected: `receipt_rpc.test.sql` fails with `function
  public.save_receipt_transaction(...) does not exist`; the other files pass (188 tests).

- [ ] **Step 4: Write the migration.** Header comment in the style of `20261220051234`. Then
  `alter table public.extractions add column final_json jsonb;` and the function, in this order:
  1. `p_id` null, or `p_final` null or not a JSON object → `22023`.
  2. `update public.extractions set status = 'saved', final_json = p_final where id = p_extraction_id and
     user_id = auth.uid()`; not found → `P0002`. This comes first on purpose: the row lock makes two saves with
     the same id wait for each other, so the second one updates instead of failing with `23505`.
  3. `create_transaction_with_lines('expense', …, p_id => p_id)`.
  4. `update public.transactions set source = 'receipt', extraction_id = p_extraction_id where id = p_id and
     user_id = auth.uid()`, then `return p_id`.

- [ ] **Step 5: Run** `supabase db reset && supabase test db`. Expected: `Files=7, Tests=207`, `Result: PASS`.

- [ ] **Step 6: Switch off** the local database (`supabase stop`) and Docker. Expected: `docker info` fails.

---

### Task 2: Retry limit and default model

**Files:**
- Modify: `supabase/functions/extract-document/provider.ts`, `groq.ts`, `gemini.ts`, `extract.ts`
- Test: `provider_test.ts`, `groq_test.ts`, `extract_test.ts` (same folder)

**Interfaces:**
- Produces: `BaseRequest.maxRetryWaitMs?: number` ("Longest wait before a retry. When the API asks for more,
  the error is thrown at once."), and
  `withRetries<T>(attempt, maxRetries, sleep, maxWaitMs?: number): Promise<T>`. Without `maxWaitMs` it behaves as
  today. `DEFAULT_EXTRACT_MODEL = "groq/qwen/qwen3.8-27b:none"`.

- [ ] **Step 1: Write the failing tests.**

```ts
Deno.test("withRetries: a wait longer than the limit is not started", async () => {
  const waits: number[] = [];
  let calls = 0;
  const error = await assertRejects(
    () =>
      withRetries(
        () => {
          calls++;
          return Promise.reject(new ExtractError("busy", "http", 429, 19_500));
        },
        1,
        (ms) => Promise.resolve(void waits.push(ms)),
        10_000,
      ),
    ExtractError,
  );
  assertEquals([calls, waits, error.status], [1, [], 429]);
});
```

  Also: `withRetries: a wait within the limit is used` (429 asking 3 s, then success: `calls` 2, `waits`
  `[3000]`); `extractWithGroq: passes maxRetryWaitMs on` (a 429 with `retry-after: 20`, `maxRetryWaitMs: 10_000`:
  one fetch, rejects); the same for Gemini; and in `extract_test.ts` replace the last test with
  `DEFAULT_EXTRACT_MODEL is Groq Qwen in instruct mode`: provider `groq`, model `qwen/qwen3.8-27b`, level `none`.

- [ ] **Step 2: Run** `deno task test`. Expected: the new tests FAIL; the rest pass.
- [ ] **Step 3: Implement** the option, pass `req.maxRetryWaitMs` from both clients, change the default.
- [ ] **Step 4: Run** `deno task test`. Expected: `86 passed`, including `[20_000]` and `[14_000, 3_000]` unchanged.

---

### Task 3: `store.ts`

**Files:**
- Create: `supabase/functions/extract-document/store.ts`
- Test: `supabase/functions/extract-document/store_test.ts`

**Interfaces:**
- Consumes: `RecentTransaction`, `WarningCode` (`validate.ts`), `Draft`, `DocType` (`schema.ts`).
- Produces:

```ts
export interface NewExtraction {
  doc_type: DocType;
  model: string;
  /** The normalized draft, exactly as sent to the app. */
  raw_json: Draft;
  warnings: WarningCode[];
}
/** Everything the function reads or writes, always as the signed-in user (RLS). */
export interface ScanStore {
  hasActiveWallet(): Promise<boolean>;
  hasActiveExpenseCategory(): Promise<boolean>;
  countReadsSince(since: Date): Promise<number>;
  /** The user's expenses of exactly `total`, at most DUPLICATE_WINDOW_MS from `at`. */
  expensesNear(at: Date, total: number): Promise<RecentTransaction[]>;
  /** Returns the new row's id. */
  saveExtraction(row: NewExtraction): Promise<string>;
}
/** Carries only a code, never a database message. */
export class StoreError extends Error { constructor(readonly code: string); }
export function supabaseStore(client: SupabaseClient): ScanStore;
```

- [ ] **Step 1: Write the failing tests** with a real client on a recorded `fetch`
  (`createClient("http://supabase.test", "k", { global: { fetch }, auth: { persistSession: false,
  autoRefreshToken: false } })`; this works without network permission). Assert the request and the result:

| Test | Request | Result |
| --- | --- | --- |
| active wallet | `HEAD /rest/v1/wallets?select=id&archived=eq.false` | count 2 → `true`; count 0 → `false` |
| active category | `POST /rest/v1/rpc/has_active_expense_category` | body `true` → `true` |
| reads since | `HEAD /rest/v1/extractions`, `created_at=gte.2026-12-22T17:00:00.000Z` | count 7 → `7` |
| expenses near | `type=eq.expense`, `total_amount=eq.92900`, `occurred_at` from 05.33 to 05.43 UTC for `at` 05.38 | `[{ merchant: "Warung Sari", total: 92900, occurred_at }]` |
| save | `POST /rest/v1/extractions` with exactly the four `NewExtraction` keys | the returned `id` |
| a database error | 403 `{"code":"42501","message":"secret text"}` on save | rejects `StoreError`, `code` `42501`, `message` without `secret text` |

- [ ] **Step 2: Run** `deno task test`. Expected: FAIL, `Module not found … store.ts`.
- [ ] **Step 3: Implement** `store.ts`. An error without a code (HEAD has no body) uses the HTTP status as code.
- [ ] **Step 4: Run** `deno task test && deno task check`. Expected: PASS.

---

### Task 4: `handler.ts`

**Files:**
- Create: `supabase/functions/extract-document/handler.ts`
- Test: `supabase/functions/extract-document/handler_test.ts`

**Interfaces:**
- Consumes: `ScanStore`, `StoreError` (Task 3), `BaseRequest.maxRetryWaitMs` (Task 2), `parseModelSpec`,
  `extractDocument`, `normalizeDraft`, `validateDraft`.
- Produces:

```ts
export const DAILY_LIMIT = 30;
export const MAX_IMAGE_BYTES = 4 * 1024 * 1024;
export const MAX_BODY_BYTES = 6 * 1024 * 1024;
export type ErrorCode = "UNAUTHORIZED" | "BAD_REQUEST" | "IMAGE_TOO_LARGE" | "NO_WALLET" | "NO_CATEGORY"
  | "DAILY_LIMIT" | "AI_BUSY" | "AI_QUOTA" | "AI_FAILED" | "INTERNAL";
export interface LogEntry {
  code: "OK" | ErrorCode;
  ms: number;
  tokens?: TokenUsage;
  /** A short code, never a message: "ai_http_401", "ai_output", "db_42501", "config", "unexpected". */
  cause?: string;
}
export interface ScanDeps {
  /** Null when the caller is not a signed-in user. */
  authenticate(req: Request): Promise<ScanStore | null>;
  modelSpec: string;
  apiKeyFor(provider: Provider): string | undefined;
  extract(spec: ModelSpec, req: BaseRequest): Promise<ExtractResponse>;
  now(): Date;
  log(entry: LogEntry): void;
}
/** 00.00 in Jakarta of the day `now` falls in. */
export function wibDayStart(now: Date): Date;
export function handleExtract(req: Request, deps: ScanDeps): Promise<Response>;
```

- [ ] **Step 1: Write the failing tests.** One helper, `run({ store?, deps?, body?, headers?, method? })`,
  returns `{ status, body, logs, extractCalls, saved }`. Defaults: `now` = `2026-12-23T05:40:00Z`, image
  `"AAAA"`, `image/jpeg`, hint `receipt`, a store that passes the gate with 0 reads, and an AI answer for
  Warung Sari: `2026-12-23T12:38:00`, items 50000 and 32000, tax 10000, total 92900.

```ts
Deno.test("a good photo: draft, warnings and id", async () => {
  const r = await run({});
  assertEquals(r.status, 200);
  assertEquals(r.body.extraction_id, "ae000000-0000-0000-0000-000000000001");
  assertEquals(r.body.draft.total, 92900);
  assertEquals(r.body.warnings, ["TOTAL_MISMATCH"]);
  assertEquals(r.saved, [{
    doc_type: "receipt",
    model: "groq/qwen/qwen3.8-27b:none",
    raw_json: r.body.draft,
    warnings: ["TOTAL_MISMATCH"],
  }]);
});

Deno.test("the AI gets the function's own limits", async () => {
  const [{ req }] = (await run({})).extractCalls;
  assertEquals([req.timeoutMs, req.maxRetries, req.maxRetryWaitMs], [20_000, 1, 10_000]);
  assertEquals([req.mimeType, req.docTypeHint], ["image/jpeg", "receipt"]);
});

Deno.test("the day starts at 00.00 WIB", () => {
  assertEquals(wibDayStart(new Date("2026-12-23T16:59:59Z")).toISOString(), "2026-12-22T17:00:00.000Z");
  assertEquals(wibDayStart(new Date("2026-12-23T17:00:00Z")).toISOString(), "2026-12-23T17:00:00.000Z");
});

Deno.test("an AI error body is never logged or returned", async () => {
  const text = 'Groq HTTP 400: {"failed_generation":"Warung Sari 92.900"} key gsk_test';
  const r = await run({ extractError: new ExtractError(text, "http", 400) });
  assertEquals([r.status, r.body], [502, { code: "AI_FAILED" }]);
  const seen = JSON.stringify([r.logs, r.body]);
  for (const secret of ["Warung", "92.900", "gsk_", "AAAA"]) assertEquals(seen.includes(secret), false);
  assertEquals(r.logs, [{ code: "AI_FAILED", ms: r.logs[0].ms, cause: "ai_http_400" }]);
});
```

  Table-driven, each checking status, `{ code }`, one log entry, and that the AI was not called for the rows
  before it:

| Case | Answer |
| --- | --- |
| `authenticate` returns null | 401 `UNAUTHORIZED`, and the store is never used |
| method GET; body `not json`; `image/gif`; hint `foo`; image `""`; image `"AA*A"`; image `"AAA"` | 400 `BAD_REQUEST` |
| base64 of 4 MB exactly / 4 MB + 1 byte | 200 / 413 `IMAGE_TOO_LARGE` |
| header `content-length: 6291457` | 413 `IMAGE_TOO_LARGE`, body not read |
| no wallet (also when the category is missing too) / no category | 403 `NO_WALLET` / 403 `NO_CATEGORY` |
| 29 reads / 30 reads | 200 / 429 `DAILY_LIMIT` |
| AI: `network`; HTTP 429; HTTP 503 | 503 `AI_BUSY`, cause `ai_network`, `ai_http_429`, `ai_http_503` |
| AI: `quota` | 503 `AI_QUOTA`, cause `ai_quota` |
| AI: `output`; HTTP 413 | 502 `AI_FAILED` |
| AI: HTTP 401; HTTP 404 | 500 `INTERNAL`, cause `ai_http_401`, `ai_http_404` |
| `modelSpec: "groq/x:bad"`; no API key | 500 `INTERNAL`, cause `config` |
| `saveExtraction` throws `StoreError("42501")` | 500 `INTERNAL`, cause `db_42501`, with `tokens` |
| the store throws `new Error("Warung Sari")` | 500 `INTERNAL`, cause `unexpected`; `Warung` not in the log |

  And: `POSSIBLE_DUPLICATE` when `expensesNear` returns Warung Sari, 92900, 12.36 (it was asked with 12.38 WIB
  and 92900); `no date or total: no duplicate check, still a draft` (AI answers null for one, then the other:
  200, `expensesNear` not called); an `unknown` document is 200 with `UNSUPPORTED_DOCUMENT` and is saved; a
  good read logs exactly `{ code: "OK", ms, tokens }`.

- [ ] **Step 2: Run** `deno task test`. Expected: FAIL, `Module not found … handler.ts`.
- [ ] **Step 3: Implement** `handler.ts`. Work out the image size from the base64 length and its padding, without
  decoding. The three checks before the AI may run at the same time, but answer in the order above. Everything
  after login runs inside one `try`, so no request ends without a log entry.
- [ ] **Step 4: Run** `deno task test && deno task check && deno fmt --check supabase/functions tools/eval`.
  Expected: PASS, no formatting changes.

---

### Task 5: `index.ts` and configuration

**Files:**
- Create: `supabase/functions/extract-document/index.ts`
- Modify: `supabase/config.jsonc`, `deno.lock` (by Deno)

**Interfaces:**
- Consumes: `handleExtract`, `supabaseStore`, `extractDocument`, `DEFAULT_EXTRACT_MODEL`, `API_KEY_ENV`.
- Produces: `export default { fetch(req: Request): Promise<Response> }`.

- [ ] **Step 1: Add to `config.jsonc`**, before `"analytics"`:

```jsonc
  "functions": {
    "extract-document": {
      // Only signed-in users; the function checks the session again itself.
      "verify_jwt": true
    }
  },
```

- [ ] **Step 2: Write `index.ts`.** `authenticate`: `verifyAuth(req, { auth: "user" })`; an error gives null, else
  `supabaseStore(createContextClient({ auth: { token: data.token } }))`. `modelSpec`:
  `Deno.env.get("EXTRACT_MODEL") || DEFAULT_EXTRACT_MODEL`. `log`: `console.log(JSON.stringify(entry))`.

- [ ] **Step 3: Check it answers**, without Docker or a real key:

```bash
SUPABASE_URL=http://supabase.test SUPABASE_PUBLISHABLE_KEYS='{"default":"k"}' SUPABASE_JWKS='{"keys":[]}' \
  deno serve --port 8977 --allow-env --allow-net supabase/functions/extract-document/index.ts
```

  `curl -s -i -X POST localhost:8977` and the same with `-H 'Authorization: Bearer abc'`. Expected both times:
  `401` and `{"code":"UNAUTHORIZED"}`; the server prints `{"code":"UNAUTHORIZED","ms":…}`. No secret key is set,
  so this also shows that none is needed. Stop the server.

- [ ] **Step 4: Run** `deno task test && deno task check`. Expected: PASS.

---

### Task 6: Accuracy from saved scans

**Files:**
- Create: `tools/eval/score_scans.ts`
- Modify: `deno.json` (task `score-scans`: `deno run --allow-read=tools/eval/out tools/eval/score_scans.ts`),
  `tools/eval/README.md` (short section "Akurasi dari pemakaian nyata")
- Test: `tools/eval/score_scans_test.ts`

**Interfaces:**
- Consumes: `scoreDocument`, `summarize`, `Summary`, `GroundTruth` from `metrics.ts`.
- Produces: the shape that Part 2 sends as `p_final`:

```ts
export interface FinalReceipt {
  doc_type: "receipt";
  merchant_or_party: string | null;
  /** WIB, "YYYY-MM-DDTHH:MM". */
  occurred_at: string;
  total: number;
  items: { name: string; amount: number }[];
  tax: number;
  service_charge: number;
  discount: number;
  rounding: number;
  /** The difference the user accepted with "Pakai total"; 0 when there was none. */
  accepted_difference: number;
}
export interface SavedScan { id: string; raw_json: Draft; warnings: string[]; final_json: FinalReceipt }
export function scoreScans(scans: SavedScan[]): { summary: Summary; byHand: string[] };
export function formatScore(result: ReturnType<typeof scoreScans>): string;
```

- [ ] **Step 1: Write the failing tests:** a correct scan scores total 1/1 and F1 1; one item read as 32000
  instead of 32900 gives `tp 1, fp 1, fn 1`; a scan with `accepted_difference: 900` is left out of the summary and
  its id is in `byHand`; an empty list gives rates of `null` and does not throw; `formatScore` prints
  `Total benar: 10/10 (100,0%), target D7 ≥ 98%: lolos` and, for F1 0.85, `target D7 ≥ 90%: belum`.
- [ ] **Step 2: Run** `deno task test`. Expected: FAIL, module not found.
- [ ] **Step 3: Implement.** The command reads `tools/eval/out/scans.json` (git-ignored: personal data).
- [ ] **Step 4: Run** `deno task test && deno task check`. Expected: PASS.

---

### Task 7: Cloud, one permission at a time

- [ ] **Step 1: The user sets the key.** Ask them to make a new key at console.groq.com, delete the one pasted
  into the chat earlier, and store the new one as `GROQ_API_KEY` in Supabase > Edge Functions > Secrets. The agent
  never asks for, sees or types it.
- [ ] **Step 2: Ask permission to apply the migration** to the cloud project `danasense`. Apply it, compare
  `list_migrations`, and rename the local file if the cloud recorded another version. Then `get_advisors`
  (security). Expected: nothing new.
- [ ] **Step 3: Ask permission to deploy the function** `extract-document` to `danasense`, `verify_jwt` on, with
  `index.ts`, `handler.ts`, `store.ts`, `extract.ts`, `provider.ts`, `groq.ts`, `gemini.ts`, `normalize.ts`,
  `validate.ts`, `schema.ts`, `prompt.ts` and no test file.
- [ ] **Step 4: Check it from outside:** `curl -s -o /dev/null -w '%{http_code}' -X POST
  https://garqbvufnqrkafldkpde.supabase.co/functions/v1/extract-document`. Expected: `401`. A real read needs a
  signed-in user, so it is tested in Part 2.
- [ ] **Step 5: Update the documents:** `CLAUDE.md` (structure: the function's files, pgTAP list, commands
  `deno task score-scans`), `PLAN.md` §6 (`final_json`, the new RPC) and §8 (error table, limits).

## Final checks

- [ ] `deno task test`, `deno task check` — Expected: all pass.
- [ ] `supabase test db` passed in Task 1 with `Tests=207`; run it again (Docker, with permission) only if the
  migration changed after that.
- [ ] `git grep -nE "gsk_[A-Za-z0-9]{20}|sb_secret_|service_role" -- supabase/functions tools app` — Expected: no
  key; only text that says a key is not used.
- [ ] Docker is off and no `deno serve` is left running.
- [ ] Review the whole diff against this plan and spec §8.
- [ ] Report to the user: results, what was put in the cloud, and that there is no screen to try yet. Commit when
  they ask for it. Then start Part 2.

## Not in this part

Any app code, BCA and QRIS documents (Phase 5), CORS for a web client, and stricter abuse limits: anyone who can
sign in can use 30 reads a day (spec §15).
