# Free AI Providers (Gemini Flash-Lite + Groq Qwen) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let the document extractor and the Phase 2 eval run on free AI tiers (Gemini Flash-Lite
and Groq Qwen 3.8 27B), compare them side by side, and survive daily quotas by resuming from a
per-document cache.

**Architecture:** A small provider layer (`provider.ts`) holds the shared types, the model-spec
parser, error classification (incl. daily-quota detection) and the retry loop. `gemini.ts` and a new
`groq.ts` implement one function each; `extract.ts` dispatches on the parsed spec. The eval runner
gains a file cache keyed by image + model + prompt, stops a candidate when its quota runs out, and
skips candidates whose API key is missing.

**Tech Stack:** Deno 2 + TypeScript, `@std/assert`, `@std/encoding`, Web Crypto (`crypto.subtle`)
for SHA-256. No new dependencies.

**Spec:** `docs/superpowers/specs/2026-12-18-free-ai-providers-design.md`

## Global Constraints

- Deno is at `/root/.local/bin/deno`: run `export PATH=/root/.local/bin:$PATH` first.
- Verification commands (repo root): `deno task test`, `deno task check`, `deno fmt --check`
  (lineWidth 100 from `deno.json`). Baseline before this plan: 47 tests pass.
- API keys come only from env vars `GEMINI_API_KEY` / `GROQ_API_KEY`. Never put them in URLs,
  request bodies, cache files, logs, or error messages.
- CLI/report text in Indonesian; code, identifiers and comments in English.
- `PROMPT_VERSION` stays `"2026-12-19.2"`; prompt text and `EXTRACTION_SCHEMA` (sent to Gemini) are
  not changed.
- Model spec format `[provider/]model[:level]`. No known prefix means Gemini. Levels: Gemini
  `minimal | low | medium | high | xhigh`; Groq `none | low | medium | high | default`.
- Default eval candidates: `gemini-3.5-flash-lite:minimal,groq/qwen/qwen3.8-27b:none`.
  `DEFAULT_EXTRACT_MODEL = "gemini-3.5-flash-lite:minimal"`.
- Groq endpoint: `https://api.groq.com/openai/v1/chat/completions`.
- Daily quota = HTTP 429 whose requested wait is > 90 s (`MAX_RETRY_WAIT_MS = 90_000`) or whose
  body mentions a per-day limit. Never retried.
- Cache lives under `tools/eval/out/cache/` (already git-ignored via `tools/eval/out/`).
- Commit on branch `claude/zen-bohr-lcm299`; commit messages end with the session attribution
  lines.

## Review Focus

1. A Gemini **per-minute** 429 ("Please retry in 14s", quotaId `...PerMinute...`) must keep
   retrying, not be mistaken for the daily quota and stop the candidate. → Task 1 test
   `httpError classifies 429s`.
2. Only one key set (e.g. only `GEMINI_API_KEY`) with the default candidates: the other candidate is
   skipped with a clear message and the run continues. → Task 4 test `selectRunnable ...`.
3. Ground truth corrected after a cached run: scores must follow the new truth without calling the
   API again. → Task 4 test `cached output is re-scored against edited ground truth`.
4. A half-written or corrupt cache file (Ctrl-C mid-run): treated as a miss, never a crash. → Task 4
   test `readCache: corrupt file is a miss` + atomic write.
5. Groq answer cut off (`finish_reason: "length"`) or empty on a very long receipt: counted as a
   wrong document, cached, run continues. → Task 2 test `truncated or empty output ...`.

---

### Task 1: Provider core, Gemini on top of it

**Files:**
- Create: `supabase/functions/extract-document/provider.ts`
- Create: `supabase/functions/extract-document/provider_test.ts`
- Modify: `supabase/functions/extract-document/gemini.ts`
- Modify: `supabase/functions/extract-document/gemini_test.ts`
- Modify (imports/renames only, so `deno task check` stays green): `tools/eval/report.ts`,
  `tools/eval/report_test.ts`, `tools/eval/run_eval.ts`

**Interfaces:**
- Produces (`provider.ts`):
  - `type Provider = "gemini" | "groq"`
  - `const LEVELS: Record<Provider, readonly string[]>` (values from Global Constraints)
  - `interface ModelSpec { provider: Provider; model: string; level?: string; label: string }`
    (`label` = the spec string as given, trimmed)
  - `function parseModelSpec(spec: string): ModelSpec`
  - `interface TokenUsage { input: number; output: number; thought: number; cached: number }`
  - `interface ExtractResponse { raw: unknown; usage: TokenUsage; responseId: string | null }`
  - `type ExtractErrorKind = "network" | "http" | "quota" | "output"`
  - `class ExtractError extends Error` with
    `constructor(message: string, readonly kind: ExtractErrorKind, readonly status: number | null = null, readonly retryAfterMs: number | null = null)`
    and getter `retryable: boolean` (true for `network`, and for `http` with status 429 or ≥ 500)
  - `const MAX_RETRY_WAIT_MS = 90_000`
  - `function retryAfterMs(header: string | null, body: string): number | null`
  - `function httpError(provider: string, status: number, body: string, retryAfterHeader: string | null): ExtractError`
    (message `` `${provider} HTTP ${status}: ${body.slice(0, 500)}` ``)
  - `function parseJsonOutput(text: string): unknown` (throws `ExtractError` kind `output`,
    message contains `not valid JSON`)
  - `interface BaseRequest { apiKey: string; imageBase64: string; mimeType: string; docTypeHint: DocTypeHint; fetchFn?: typeof fetch; timeoutMs?: number; maxRetries?: number; sleep?: (ms: number) => Promise<void> }`
  - `interface ProviderRequest extends BaseRequest { model: string; level?: string }`
  - `function withRetries<T>(attempt: () => Promise<T>, maxRetries: number, sleep: (ms: number) => Promise<void>): Promise<T>`
- Produces (`gemini.ts`): `buildRequestBody(req: ProviderRequest)`, `extractOutputText(interaction: unknown): string`,
  `extractWithGemini(req: ProviderRequest): Promise<ExtractResponse>`, `GEMINI_ENDPOINT`.
  Removed from `gemini.ts`: `GeminiError`, `ThinkingLevel`, `TokenUsage`, `ExtractResponse`,
  `ExtractRequest`, `retryAfterMs`, `MAX_RETRY_WAIT_MS`, `DEFAULT_GEMINI_MODEL`, `extractDocument`.

- [ ] **Step 1: Write the failing tests in `provider_test.ts`**

  - `parseModelSpec: Gemini without prefix` —
    `"gemini-3.5-flash-lite:minimal"` → `{ provider: "gemini", model: "gemini-3.5-flash-lite", level: "minimal", label: "gemini-3.5-flash-lite:minimal" }`;
    `"gemini-helium"` → `level: undefined`; `"gemini/gemini-helium:low"` → provider `gemini`, model
    `gemini-helium`.
  - `parseModelSpec: Groq ids keep their slash` — `"groq/qwen/qwen3.8-27b:none"` →
    `{ provider: "groq", model: "qwen/qwen3.8-27b", level: "none", label: "groq/qwen/qwen3.8-27b:none" }`.
  - `parseModelSpec: rejects bad specs` — `assertThrows` with message containing the bad level for
    `"groq/qwen/qwen3.8-27b:minimal"` (`"minimal"`) and `"gemini-helium:none"` (`"none"`); also throws
    for `""` and `"groq/"`.
  - `retryAfterMs reads header and body` — `("3", "")` → 3000; `(null, "Please retry in 14s")` →
    14000; `(null, "Please try again in 7m12.5s")` → 432500; `(null, "Please retry in 41m3s")` →
    2463000; `(null, "busy")` → null.
  - `httpError classifies 429s` —
    - Gemini per-minute body
      `'{"error":{"message":"Rate limit exceeded (limit: 5 requests per minute on Free Tier). Please retry in 14s or upgrade.","details":[{"violations":[{"quotaId":"GenerateRequestsPerMinutePerProjectPerModel-FreeTier"}]}]}}'`
      → kind `http`, `retryable` true, `retryAfterMs` 14000.
    - Gemini per-day body
      `'{"error":{"message":"Quota exceeded for metric: generate_content_free_tier_requests, limit: 20. Please retry in 41m3s.","details":[{"violations":[{"quotaId":"GenerateRequestsPerDayPerProjectPerModel-FreeTier"}]}]}}'`
      → kind `quota`, `retryable` false.
    - Groq RPD body
      `"Rate limit reached for model \`qwen/qwen3.8-27b\` on requests per day (RPD): Limit 100, Used 100, Requested 1. Please try again in 14m24s."`
      → kind `quota`.
    - Groq TPM body `"... on tokens per minute (TPM): Limit 8000, Used 6500, Requested 4100. Please try again in 19.5s."`
      with header `"20"` → kind `http`, `retryable` true, `retryAfterMs` 20000.
    - 429 with header `"3600"` and body `"slow down"` → kind `quota`.
    - 503 → `http`, retryable; 400 → `http`, not retryable.
  - `parseJsonOutput` — `'{"a":1}'` → `{ a: 1 }`; `"hello"` → rejects/throws `ExtractError` with
    kind `output`.

- [ ] **Step 2: Run them to verify they fail**

  Run: `deno test --allow-read --allow-write supabase/functions/extract-document/provider_test.ts`
  Expected: FAIL (module `./provider.ts` not found).

- [ ] **Step 3: Implement `provider.ts`**

  - `parseModelSpec`: split level on the last `:`; if the remainder starts with `gemini/` or `groq/`
    strip it and set the provider, else provider `gemini`; validate level against `LEVELS`; empty
    model → throw.
  - `retryAfterMs`: header (seconds) wins; else body regex
    `/(?:retry|try again) in (?:(\d+)m)?(\d+(?:\.\d+)?)s/i`, result `Math.ceil` ms.
  - `httpError`: wait = `retryAfterMs(header, body)`. Status 429 and (wait > `MAX_RETRY_WAIT_MS` or
    body matches `/per[ _-]?day|daily/i`) → kind `quota`; otherwise kind `http` with the wait.
  - `withRetries`: the loop now in `gemini.ts` (backoff `1000 * 2 ** (attempt - 1)`, at least the
    API's wait, capped at `MAX_RETRY_WAIT_MS`); non-`ExtractError` throws become
    `new ExtractError(\`Network error: ${message}\`, "network")`; stop on `!retryable`.

- [ ] **Step 4: Move `gemini.ts` onto `provider.ts`**

  Rename `extractDocument` → `extractWithGemini(req: ProviderRequest)`; `thinkingLevel` → `level`
  (still sent as `generation_config.thinking_level`); errors become `httpError("Gemini", …)` and
  `ExtractError(…, "output")` for "no steps", "no text output", non-`completed` status and invalid
  JSON; `interactionId` → `responseId`. Request body and headers unchanged. Update the header
  comment to say the shared parts live in `provider.ts`.

- [ ] **Step 5: Update `gemini_test.ts`**

  Mechanical renames (`GeminiError` → `ExtractError`, `thinkingLevel` → `level`,
  `extractDocument` → `extractWithGemini`, `interactionId` → `responseId`) plus one new test:
  `extractWithGemini: daily quota is not retried` — fetch returns the Gemini per-day 429 body from
  Step 1 → rejects with `ExtractError` kind `quota`, fetch called once.

- [ ] **Step 6: Fix eval imports so the repo type-checks**

  `report.ts`: `TokenUsage` from `provider.ts`; `Candidate.thinkingLevel` becomes `level?: string`
  (keep current parse logic for now). `report_test.ts`: `thinkingLevel` → `level`. `run_eval.ts`:
  `extractWithGemini({ …, level: candidate.level })`, `ExtractError` instead of `GeminiError`,
  `TokenUsage` from `provider.ts`.

- [ ] **Step 7: Verify**

  Run: `deno task test && deno task check && deno fmt --check`
  Expected: all tests pass (47 old + new), check and fmt clean.

- [ ] **Step 8: Commit** — `git add` the six files; message `Extract shared provider layer; Gemini uses it`.

---

### Task 2: Strict schema, Groq client, provider dispatch

**Files:**
- Modify: `supabase/functions/extract-document/schema.ts`
- Create: `supabase/functions/extract-document/schema_test.ts`
- Create: `supabase/functions/extract-document/groq.ts`
- Create: `supabase/functions/extract-document/groq_test.ts`
- Create: `supabase/functions/extract-document/extract.ts`
- Create: `supabase/functions/extract-document/extract_test.ts`
- Modify: `supabase/functions/extract-document/prompt.ts` (header comment only: "Prompt for the
  extraction model (Gemini or Groq)")

**Interfaces:**
- Consumes: everything `provider.ts` produces (Task 1); `extractWithGemini`, `GEMINI_ENDPOINT`.
- Produces:
  - `schema.ts`: `function toStrictSchema<T>(schema: T): T` (deep copy; every node with
    `type: "object"` gets `additionalProperties: false`); `const STRICT_EXTRACTION_SCHEMA`.
    File stays import-free.
  - `groq.ts`: `const GROQ_ENDPOINT = "https://api.groq.com/openai/v1/chat/completions"`;
    `function buildGroqBody(req: ProviderRequest): Record<string, unknown>`;
    `function extractWithGroq(req: ProviderRequest): Promise<ExtractResponse>`.
  - `extract.ts`: `const DEFAULT_EXTRACT_MODEL = "gemini-3.5-flash-lite:minimal"`;
    `const API_KEY_ENV: Record<Provider, string> = { gemini: "GEMINI_API_KEY", groq: "GROQ_API_KEY" }`;
    `function extractDocument(spec: ModelSpec, req: BaseRequest): Promise<ExtractResponse>`.

- [ ] **Step 1: Write the failing tests**

  `schema_test.ts`:
  - `STRICT_EXTRACTION_SCHEMA closes every object and requires every property` — walk the schema;
    exactly 4 object nodes (root, `items.items`, `transfer`, `field_confidence`), each with
    `additionalProperties === false` and sorted `required` equal to sorted `Object.keys(properties)`.
  - `EXTRACTION_SCHEMA sent to Gemini is unchanged` —
    `JSON.stringify(EXTRACTION_SCHEMA).includes("additionalProperties") === false`.

  `groq_test.ts` (fake `fetchFn`, `sleep: () => Promise.resolve()`, model `qwen/qwen3.8-27b`,
  key `"test-key"`, image `"AAAA"`, mime `image/jpeg`):
  - `buildGroqBody: system prompt, text then image, strict schema` — `messages[0]` =
    `{ role: "system", content: SYSTEM_INSTRUCTION }`; `messages[1].content[0].type === "text"`;
    `messages[1].content[1]` = `{ type: "image_url", image_url: { url: "data:image/jpeg;base64,AAAA" } }`;
    `response_format` = `{ type: "json_schema", json_schema: { name: "extraction", strict: true, schema: STRICT_EXTRACTION_SCHEMA } }`;
    `temperature === 0`; `seed === 0`.
  - `buildGroqBody: reasoning settings follow the level` — level `"none"` →
    `reasoning_effort: "none"` and no `reasoning_format` key; `"low"` → `reasoning_effort: "low"`,
    `reasoning_format: "hidden"`; undefined → no `reasoning_effort` key, `reasoning_format: "hidden"`.
  - `extractWithGroq: parses content and usage; key only in Authorization` — response
    `{ id: "chatcmpl_1", choices: [{ message: { content: '{"doc_type":"receipt","total":25000}' }, finish_reason: "stop" }], usage: { prompt_tokens: 3100, completion_tokens: 420, completion_tokens_details: { reasoning_tokens: 120 }, prompt_tokens_details: { cached_tokens: 0 } } }`
    → `raw` `{ doc_type: "receipt", total: 25000 }`, `usage` `{ input: 3100, output: 300, thought: 120, cached: 0 }`,
    `responseId` `"chatcmpl_1"`; request header `Authorization` = `"Bearer test-key"`; URL has no
    query; request body text does not contain `"test-key"`.
  - `extractWithGroq: TPM 429 waits retry-after, then succeeds` — first 429 with header
    `retry-after: "20"`, then success → `waits` equals `[20000]`.
  - `extractWithGroq: daily limit stops without retry` — 429 with the Groq RPD body from Task 1 →
    rejects `ExtractError` kind `quota`; fetch called once.
  - `extractWithGroq: truncated or empty output is an output error` — `finish_reason: "length"` →
    kind `output`, message contains `truncated`; `content: null` → kind `output`; content `"hello"` →
    kind `output`, message contains `not valid JSON`.

  `extract_test.ts`:
  - `extractDocument routes by provider` — fake fetch records URL and parsed body;
    `parseModelSpec("gemini-3.5-flash-lite:minimal")` → URL `GEMINI_ENDPOINT`, body `model`
    `"gemini-3.5-flash-lite"`, `generation_config.thinking_level` `"minimal"`;
    `parseModelSpec("groq/qwen/qwen3.8-27b:none")` → URL `GROQ_ENDPOINT`, body `model`
    `"qwen/qwen3.8-27b"`, `reasoning_effort` `"none"`.
  - `DEFAULT_EXTRACT_MODEL is a valid Gemini spec` — `parseModelSpec(DEFAULT_EXTRACT_MODEL).provider === "gemini"`.

- [ ] **Step 2: Run them to verify they fail**

  Run: `deno test --allow-read --allow-write supabase/functions/extract-document/`
  Expected: FAIL on the missing exports/modules.

- [ ] **Step 3: Implement `toStrictSchema` + `STRICT_EXTRACTION_SCHEMA` in `schema.ts`**

- [ ] **Step 4: Implement `groq.ts`**

  POST `GROQ_ENDPOINT` with headers `Content-Type: application/json`,
  `Authorization: Bearer <key>`, `signal: AbortSignal.timeout(req.timeoutMs ?? 60_000)`, inside
  `withRetries(…, req.maxRetries ?? 2, req.sleep ?? defaultSleep)`. Non-OK →
  `httpError("Groq", status, body, headers.get("retry-after"))`. Read `choices[0]`:
  `finish_reason === "length"` → `ExtractError("Groq output truncated", "output")`; non-string
  content → `ExtractError("Groq response has no text output", "output")`; then
  `parseJsonOutput`. Usage: `output = completion_tokens - reasoning_tokens`, missing numbers → 0.
  File header comment cites the docs checked 2026-12-18 (vision, structured outputs, model card
  URLs) and notes that Groq states it does not train on API data.

- [ ] **Step 5: Implement `extract.ts`** — `switch (spec.provider)` to `extractWithGemini` /
  `extractWithGroq` with `{ ...req, model: spec.model, level: spec.level }`.

- [ ] **Step 6: Verify** — `deno task test && deno task check && deno fmt --check`; all pass.

- [ ] **Step 7: Commit** — message `Add Groq (Qwen 3.8 27B) provider with strict JSON schema`.

---

### Task 3: Eval options and report

**Files:**
- Modify: `tools/eval/report.ts`
- Modify: `tools/eval/report_test.ts`

**Interfaces:**
- Consumes: `ModelSpec`, `parseModelSpec`, `Provider`, `TokenUsage` from `provider.ts`.
- Produces (`report.ts`):
  - `type Candidate = ModelSpec`
  - `function parseCandidates(spec: string): Candidate[]` (comma-separated, trimmed, empties dropped)
  - `const DEFAULT_CANDIDATES = "gemini-3.5-flash-lite:minimal,groq/qwen/qwen3.8-27b:none"`
  - `const DEFAULT_CONCURRENCY: Record<Provider, number> = { gemini: 3, groq: 1 }`
  - `EvalOptions` gains `fresh: boolean`; `concurrency` becomes `number | null` (null = provider
    default)
  - `function concurrencyFor(candidate: Candidate, opts: EvalOptions): number`
  - `PRICES["qwen/qwen3.8-27b"] = { input: 0.8, output: 4 }` (comment: Groq model card, checked
    2026-12-18)
  - `CandidateResult` gains `planned: number; completed: number; stopped: string | null`
  - `formatReport(results, meta: { date: string; promptVersion: string; hint: string; documents: number; skipped: string[] })`

- [ ] **Step 1: Update/write the failing tests in `report_test.ts`**

  - `parseCandidates: provider prefixes and levels` —
    `"gemini-3.5-flash-lite:minimal, groq/qwen/qwen3.8-27b:none"` → the two `ModelSpec`s from
    Task 1's examples; `"gemini-helium:turbo"` throws with `"turbo"`.
  - `parseArgs: defaults and flags` — defaults: providers `["gemini", "groq"]`,
    models `["gemini-3.5-flash-lite", "qwen/qwen3.8-27b"]`, `fresh` false, `concurrency` null;
    `["--models", "gemini-4-neon:low", "--fresh", …existing flags]` → `candidates[0].level === "low"`,
    `fresh === true`.
  - `concurrencyFor: provider default unless overridden` — Gemini 3, Groq 1; with
    `parseArgs(["--concurrency", "2"])` both 2.
  - `costUsd: Groq Qwen priced` — 1M input tokens → ≈ 0.8.
  - `formatReport marks incomplete runs and explains how to resume` — one result with
    `planned: 3, completed: 1, stopped: "kuota harian habis"`, meta `skipped: ["groq/qwen/qwen3.8-27b:none (GROQ_API_KEY belum di-set)"]`
    → output includes `| ⏳ |` on that row, `1 dari 3 dokumen selesai`,
    `Jalankan perintah yang sama besok`, `Dilewati`, and the row contains neither `✅` nor `❌`.
  - Existing `formatReport shows D7 verdict…` test: add `planned: 1, completed: 1, stopped: null`
    and `skipped: []`; candidate object becomes a `ModelSpec` with `provider: "gemini"`.

- [ ] **Step 2: Run to verify failure** — `deno test --allow-read --allow-write tools/eval/report_test.ts` → FAIL.

- [ ] **Step 3: Implement the `report.ts` changes**

  Report copy (exact):
  - D7 cell: `⏳` when `completed < planned`, else `✅` / `❌`.
  - Cost column header: `Biaya/scan (jika berbayar)`.
  - Per incomplete candidate, after the tables:
    `` - `<label>`: <completed> dari <planned> dokumen selesai (<stopped>). Jalankan perintah yang sama besok untuk melanjutkan; dokumen yang sudah selesai tidak dipanggil ulang. ``
  - When `skipped` is non-empty: `Dilewati: <item>; <item>`.
  - `USAGE`: `--models` explains `[provider/]model[:level]` with both default examples; add
    `--fresh  abaikan cache, panggil ulang semua dokumen`; `--concurrency` default
    `Gemini 3, Groq 1`; last line
    `Butuh GEMINI_API_KEY dan/atau GROQ_API_KEY di environment (jangan ditulis ke file). Kandidat yang key-nya tidak ada dilewati.`

- [ ] **Step 4: Adjust `run_eval.ts` just enough to compile** — fill `planned`/`completed`
  (= entries.length), `stopped: null`, `skipped: []`, `concurrencyFor(...)`. Real behavior comes in
  Task 4.

- [ ] **Step 5: Verify** — `deno task test && deno task check && deno fmt --check`.

- [ ] **Step 6: Commit** — message `Eval: provider-prefixed model specs, resume-aware report`.

---

### Task 4: Eval cache, quota stop, missing keys

**Files:**
- Create: `tools/eval/cache.ts`
- Create: `tools/eval/cache_test.ts`
- Modify: `tools/eval/run_eval.ts`
- Modify: `tools/eval/run_eval_test.ts`
- Modify: `deno.json` (task `eval`)

**Interfaces:**
- Consumes: `extractDocument`, `API_KEY_ENV` (Task 2); `ExtractError`, `ModelSpec`, `TokenUsage`
  (Task 1); `STRICT_EXTRACTION_SCHEMA`, `EXTRACTION_SCHEMA`; `SYSTEM_INSTRUCTION`,
  `buildUserPrompt`, `PROMPT_VERSION`; `Candidate`, `EvalOptions`, `CandidateResult`,
  `concurrencyFor` (Task 3).
- Produces (`cache.ts`):
  - `const CACHE_DIR = "tools/eval/out/cache"`
  - `interface CachedCall { raw: unknown | null; error: string | null; usage: TokenUsage | null; latencyMs: number | null; createdAt: string }`
  - `function promptMaterial(spec: ModelSpec, hint: DocTypeHint): string` (JSON of
    `PROMPT_VERSION`, `SYSTEM_INSTRUCTION`, `buildUserPrompt(hint)` and the schema that provider is
    sent)
  - `async function cacheKey(imageBytes: Uint8Array, spec: ModelSpec, hint: DocTypeHint, material?: string): Promise<string>`
    (hex SHA-256 over image hash, provider, model, level, hint, material)
  - `async function readCache(dir: string, key: string): Promise<CachedCall | null>`
  - `async function writeCache(dir: string, key: string, value: CachedCall): Promise<void>`
    (mkdir -p, write `<key>.json.tmp`, then rename to `<key>.json`)
- Produces (`run_eval.ts`):
  - `interface RunnableCandidate { candidate: Candidate; apiKey: string }`
  - `function selectRunnable(candidates: Candidate[], getEnv: (name: string) => string | undefined): { runnable: RunnableCandidate[]; skipped: string[] }`
    (skipped item text: `` `${label} (${ENV} belum di-set)` ``)
  - `interface RunDeps { extract: typeof extractDocument; cacheDir: string; now: () => Date }`
  - `async function runCandidate(rc: RunnableCandidate, entries: DatasetEntry[], opts: EvalOptions, deps: RunDeps): Promise<{ result: CandidateResult; docs: DocResult[] }>`
  - `DocResult` gains `fromCache: boolean`.

- [ ] **Step 1: Write the failing tests**

  `cache_test.ts`:
  - `cacheKey changes with image, model, level, hint and prompt` — base key equals itself on a
    second call; changing image bytes, model, level, hint, or `material` each yields a different key.
  - `readCache/writeCache round trip` — temp dir; written value reads back equal; no `.tmp` file left.
  - `readCache: missing or corrupt file is a miss` — missing key → null; file containing `"{ half"`
    → null.

  `run_eval_test.ts` (temp dataset of 3 QRIS docs `a`, `b`, `c` built like the existing `valid()`
  helper with `total: 25000`; temp cache dir; `now: () => new Date("2026-12-18T12:00:00Z")`; fake
  `extract` counts calls and returns a full QRIS raw object with `total: 25000`;
  `opts = parseArgs(["--concurrency", "1"])`):
  - `selectRunnable skips candidates without a key` — env has only `GEMINI_API_KEY` → runnable
    labels `["gemini-3.5-flash-lite:minimal"]`, skipped
    `["groq/qwen/qwen3.8-27b:none (GROQ_API_KEY belum di-set)"]`.
  - `runCandidate caches results; second run uses them; --fresh calls again` — calls 3, then 0
    (all `fromCache`, same `score.total` values), then 3 with `fresh: true`; no file in the cache dir
    contains the API key string.
  - `runCandidate stops a candidate when the daily quota runs out` — fake: `a` ok, `b` throws
    `new ExtractError("x", "quota")` → calls 2, `completed` 1, `planned` 3, `stopped` non-null,
    `c` never requested. Second run with an always-ok fake → calls 2 (`a` cached), `completed` 3,
    `stopped` null.
  - `runCandidate caches broken model output but not network errors` — fake: `a` throws kind
    `output`, `b` throws kind `network`, `c` ok → first run `completed` 3 with 2 errors; second run
    calls 1 (only `b`).
  - `cached output is re-scored against edited ground truth` — run once (score.total true), rewrite
    `a.json` with `total: 26000`, reload dataset, run again → 0 calls, `a`'s `score.total` false.

- [ ] **Step 2: Run to verify failure** — `deno test --allow-read --allow-write tools/eval/` → FAIL.

- [ ] **Step 3: Implement `cache.ts`**

- [ ] **Step 4: Implement the runner changes in `run_eval.ts`**

  Per document, in this order: skip if the candidate is stopped → read image → `cacheKey` →
  `readCache` unless `opts.fresh` → on miss call `deps.extract(rc.candidate, { apiKey, imageBase64, mimeType, docTypeHint, maxRetries: 6 })`.
  Success → `writeCache` with raw, usage, latency. `ExtractError` kind `output` → `writeCache` with
  `error`, count as error. Kind `quota` → set `stopped = "kuota harian habis"`, document not
  scored. Any other error → count as error, not cached. Score cached and fresh results the same way
  (`normalizeDraft` → `validateDraft(draft, { now: deps.now() })` → `scoreDocument`).
  `planned = entries.length`, `completed = docs.length`. Usage/cost/latency averages use docs that
  have usage (cached included). Progress line appends ` (cache)` or ` ✗`.
  `main()`: `selectRunnable(opts.candidates, (n) => Deno.env.get(n))`; print each skipped item as
  `! Dilewati: …`; if none runnable print
  `Tidak ada kandidat yang bisa dijalankan. Set GEMINI_API_KEY dan/atau GROQ_API_KEY (jangan simpan di file).`
  and exit 2; pass `skipped` to `formatReport`; `deps = { extract: extractDocument, cacheDir: CACHE_DIR, now: () => new Date() }`.

- [ ] **Step 5: Update `deno.json` task `eval`** —
  `--allow-env=GEMINI_API_KEY,GROQ_API_KEY --allow-net=generativelanguage.googleapis.com,api.groq.com`
  (read/write flags unchanged).

- [ ] **Step 6: Verify** — `deno task test && deno task check && deno fmt --check`; then
  `deno task eval -- --help` prints the new `USAGE` (exit 0) and `env -u GEMINI_API_KEY -u GROQ_API_KEY deno task eval`
  prints the "Tidak ada kandidat…" message and exits 2.

- [ ] **Step 7: Commit** — message `Eval: per-document cache, resume after daily quota, skip missing keys`.

---

### Task 5: Documentation

**Files:**
- Modify: `CLAUDE.md`, `PLAN.md`, `README.md`, `tools/eval/README.md`, `tools/eval/RESULTS.md`

**Interfaces:**
- Consumes: final CLI flags and defaults from Tasks 3–4.

- [ ] **Step 1: `CLAUDE.md`**
  - Rule 8: secrets list becomes `GEMINI_API_KEY`, `GROQ_API_KEY`, service role key.
  - Decisions table: add rows "Pembaca dokumen (mengganti PLAN.md §2)" → "Model gratis: Gemini
    Flash-Lite dan Groq Qwen 3.8 27B dibandingkan lewat eval; yang lolos D7 dipakai, dipilih lewat
    secret `EXTRACT_MODEL`" and "Tier API" → "Tier gratis (Gemini & Groq). Data tier gratis Gemini
    dipakai Google (desain 2026-12-18, disetujui user)". The eval-key row covers both keys.
  - Struktur/Perintah lines mention Groq and both keys.
- [ ] **Step 2: `PLAN.md`** (append "(diubah 2026-12-18)" where text changes)
  - §2 "Pembaca dokumen" row; §4 Secrets line → `GEMINI_API_KEY`, `GROQ_API_KEY`, `EXTRACT_MODEL`
    (format `[provider/]model[:level]`, default `gemini-3.5-flash-lite:minimal`); §4 AI bullets:
    Groq chat completions + `json_schema` strict; replace "Gunakan tier berbayar" with the free-tier
    decision and its privacy note.
  - §8 step 4 "Panggil Gemini" → "Panggil model sesuai `EXTRACT_MODEL`"; heading "Skema keluaran
    Gemini" → "Skema keluaran model".
  - §10 Fase 2 compare line → "Gemini Flash-Lite vs Groq Qwen 3.8 27B (Flash/Pro bila perlu)".
  - §12 secrets bullet lists both keys; cost bullet adds the free quotas (Gemini Flash-Lite ±500
    permintaan/hari menurut sumber pihak ketiga; Groq Qwen 100 permintaan, 8K token/menit, 200K
    token/hari).
- [ ] **Step 3: `README.md`** — description says free AI models (Google Gemini or Groq); Fase 2
  status mentions the provider comparison.
- [ ] **Step 4: `tools/eval/README.md`** — title "Evaluasi akurasi model AI (Fase 2)"; section 3:
  how to get both keys (AI Studio; console.groq.com → API Keys), `read -s` for each, default command,
  examples with `--models`, how resuming works (same command next day; `--fresh`), quota table,
  privacy note; metrics table cost row says "(jika berbayar)".
- [ ] **Step 5: `tools/eval/RESULTS.md`** — candidate table: Gemini Flash-Lite, Groq Qwen 3.8 27B,
  Gemini Flash (`gemini-helium`, ±20/hari gratis), Pro (tidak gratis); free limits and paid prices.
- [ ] **Step 6: Verify** — `deno fmt --check` (Markdown included) and
  `grep -n "tier berbayar" PLAN.md tools/eval/README.md` shows no line that still requires the paid
  tier.
- [ ] **Step 7: Commit** — message `Docs: free AI providers, resumable eval`.

---

### Task 6: Final check and push

- [ ] **Step 1:** `deno task test && deno task check && deno fmt --check` — all pass; note the test
  count.
- [ ] **Step 2:** `git push -u origin claude/zen-bohr-lcm299`.
- [ ] **Step 3:** `git fetch origin development` and confirm `origin/development` is an ancestor of
  `HEAD` (`git merge-base --is-ancestor origin/development HEAD`), then
  `git push origin HEAD:development` (fast-forward only; user approved on 2026-12-18).
