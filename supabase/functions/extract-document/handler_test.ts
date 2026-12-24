import { assertEquals } from "@std/assert";
import {
  handleExtract,
  type LogEntry,
  LoginError,
  MAX_IMAGE_BYTES,
  wibDayStart,
} from "./handler.ts";
import { type BaseRequest, ExtractError, type ModelSpec, type TokenUsage } from "./provider.ts";
import { type NewExtraction, type ScanStore, StoreError } from "./store.ts";

const USAGE: TokenUsage = { input: 3100, output: 420, thought: 0, cached: 0 };

/** Rp900 short: items 82.000 + tax 10.000 = 92.000, paid 92.900. */
const WARUNG_SARI = {
  doc_type: "receipt",
  merchant_or_party: "Warung Sari",
  occurred_at: "2026-12-23T12:38:00",
  currency: "IDR",
  items: [
    { name: "Nasi ayam", qty: 2, unit_price: 25000, amount: 50000 },
    { name: "Shampo", qty: 1, unit_price: 32000, amount: 32000 },
  ],
  discount: 0,
  tax: 10000,
  service_charge: 0,
  rounding: 0,
  admin_fee: 0,
  total: 92900,
  reference_no: null,
  payment_app: null,
  transfer: {},
  field_confidence: { total: 0.95, items: 0.95, occurred_at: 0.95, reference_no: 0.95 },
};

/** The account number is made up. */
const TO_BUDI = {
  doc_type: "bca_transfer",
  merchant_or_party: "BUDI SANTOSO",
  occurred_at: "2026-12-23T12:38:00",
  admin_fee: 2500,
  total: 250000,
  reference_no: "2612 2312 40",
  transfer: {
    bca_format: "m-BCA",
    to_account: "1234567890",
    to_name: "BUDI SANTOSO",
    note: "kos 1234567890",
    status: "m-Transfer: BERHASIL",
  },
};

const BODY = { image_base64: "AAAA", mime_type: "image/jpeg", doc_type_hint: "receipt" };

interface Options {
  store?: Partial<ScanStore>;
  loginError?: LoginError;
  modelSpec?: string;
  apiKey?: string | null;
  /** What the AI answers. */
  raw?: unknown;
  extractError?: unknown;
  /** An object is sent as JSON on top of the standard body, a string as it is. */
  body?: Record<string, unknown> | string;
  headers?: Record<string, string>;
  method?: string;
}

async function run(o: Options) {
  const logs: LogEntry[] = [];
  const saved: NewExtraction[] = [];
  const extractCalls: { spec: ModelSpec; req: BaseRequest }[] = [];
  const nearCalls: [string, number][] = [];
  const referenceCalls: string[] = [];
  const readsSince: string[] = [];
  const store: ScanStore = {
    hasActiveWallet: () => Promise.resolve(true),
    hasActiveExpenseCategory: () => Promise.resolve(true),
    countReadsSince: (since) => {
      readsSince.push(since.toISOString());
      return Promise.resolve(0);
    },
    paymentsNear: (at, total) => {
      nearCalls.push([at.toISOString(), total]);
      return Promise.resolve([]);
    },
    totalsWithReference: (key) => {
      referenceCalls.push(key);
      return Promise.resolve([]);
    },
    saveExtraction: (row) => {
      saved.push(row);
      return Promise.resolve("ae000000-0000-0000-0000-000000000001");
    },
    ...o.store,
  };
  const method = o.method ?? "POST";
  const body = typeof o.body === "string" ? o.body : JSON.stringify({ ...BODY, ...o.body });
  const req = new Request("http://localhost/extract-document", {
    method,
    headers: o.headers,
    body: method === "GET" ? undefined : body,
  });
  const res = await handleExtract(req, {
    authenticate: () => o.loginError ? Promise.reject(o.loginError) : Promise.resolve(store),
    modelSpec: o.modelSpec ?? "groq/qwen/qwen3.8-27b:none",
    apiKeyFor: () => (o.apiKey === null ? undefined : o.apiKey ?? "gsk_test"),
    extract: (spec, req) => {
      extractCalls.push({ spec, req });
      return o.extractError
        ? Promise.reject(o.extractError)
        : Promise.resolve({ raw: o.raw ?? WARUNG_SARI, usage: USAGE, responseId: null });
    },
    now: () => new Date("2026-12-23T05:40:00Z"),
    log: (entry) => logs.push(entry),
  });
  return {
    status: res.status,
    body: await res.json(),
    logs,
    saved,
    extractCalls,
    nearCalls,
    referenceCalls,
    readsSince,
    bodyUsed: req.bodyUsed,
  };
}

Deno.test("a good photo: draft, warnings and id", async () => {
  const r = await run({});
  assertEquals(r.status, 200);
  assertEquals(Object.keys(r.body), ["extraction_id", "draft", "warnings"]);
  assertEquals(r.body.extraction_id, "ae000000-0000-0000-0000-000000000001");
  assertEquals(r.body.draft.total, 92900);
  assertEquals(r.body.warnings, ["TOTAL_MISMATCH"]);
  assertEquals(r.saved, [{
    doc_type: "receipt",
    model: "groq/qwen/qwen3.8-27b:none",
    raw_json: r.body.draft,
    warnings: ["TOTAL_MISMATCH"],
  }]);
  assertEquals(r.logs, [{ code: "OK", ms: 0, tokens: USAGE }]);
});

Deno.test("the AI gets the photo, the key and the function's own limits", async () => {
  const [{ spec, req }] = (await run({})).extractCalls;
  assertEquals([spec.provider, spec.model, spec.level], ["groq", "qwen/qwen3.8-27b", "none"]);
  assertEquals([req.apiKey, req.imageBase64], ["gsk_test", "AAAA"]);
  assertEquals([req.mimeType, req.docTypeHint], ["image/jpeg", "receipt"]);
  assertEquals([req.timeoutMs, req.maxRetries, req.maxRetryWaitMs], [20_000, 1, 10_000]);
});

Deno.test("the day starts at 00.00 WIB", async () => {
  const start = (now: string) => wibDayStart(new Date(now)).toISOString();
  assertEquals(start("2026-12-23T16:59:59Z"), "2026-12-22T17:00:00.000Z");
  assertEquals(start("2026-12-23T17:00:00Z"), "2026-12-23T17:00:00.000Z");
  assertEquals((await run({})).readsSince, ["2026-12-22T17:00:00.000Z"]);
});

Deno.test("an AI error body is never logged or returned", async () => {
  const text = 'Groq HTTP 400: {"failed_generation":"Warung Sari 92.900"} key gsk_test';
  const r = await run({ extractError: new ExtractError(text, "http", 400) });
  assertEquals([r.status, r.body], [502, { code: "AI_FAILED" }]);
  const seen = JSON.stringify([r.logs, r.body]);
  for (const secret of ["Warung", "92.900", "gsk_", "AAAA"]) {
    assertEquals(seen.includes(secret), false, secret);
  }
  assertEquals(r.logs, [{ code: "AI_FAILED", ms: 0, cause: "ai_http_400" }]);
});

const count = (n: number) => ({ countReadsSince: () => Promise.resolve(n) });
const no = () => Promise.resolve(false);

/** Refused before the AI is called. */
const REFUSED: [string, Options, number, string, string?][] = [
  [
    "not signed in",
    { loginError: new LoginError("INVALID_CREDENTIALS", false) },
    401,
    "UNAUTHORIZED",
    "auth_INVALID_CREDENTIALS",
  ],
  [
    "logins cannot be checked, which is our fault",
    { loginError: new LoginError("MISSING_JWKS", true) },
    500,
    "INTERNAL",
    "auth_MISSING_JWKS",
  ],
  ["method GET", { method: "GET" }, 400, "BAD_REQUEST"],
  ["body is not JSON", { body: "not json" }, 400, "BAD_REQUEST"],
  ["body is null", { body: "null" }, 400, "BAD_REQUEST"],
  ["a GIF", { body: { mime_type: "image/gif" } }, 400, "BAD_REQUEST"],
  ["an unknown hint", { body: { doc_type_hint: "foo" } }, 400, "BAD_REQUEST"],
  ["no image", { body: { image_base64: "" } }, 400, "BAD_REQUEST"],
  ["image is a number", { body: { image_base64: 1234 } }, 400, "BAD_REQUEST"],
  ["image is not base64", { body: { image_base64: "AA*A" } }, 400, "BAD_REQUEST"],
  ["image is cut off", { body: { image_base64: "AAA" } }, 400, "BAD_REQUEST"],
  ["no wallet", { store: { hasActiveWallet: no } }, 403, "NO_WALLET"],
  ["no category", { store: { hasActiveExpenseCategory: no } }, 403, "NO_CATEGORY"],
  [
    "neither wallet nor category",
    { store: { hasActiveWallet: no, hasActiveExpenseCategory: no, ...count(30) } },
    403,
    "NO_WALLET",
  ],
  ["30 reads today", { store: count(30) }, 429, "DAILY_LIMIT"],
  ["a wrong EXTRACT_MODEL", { modelSpec: "groq/x:bad" }, 500, "INTERNAL", "config"],
  ["no API key", { apiKey: null }, 500, "INTERNAL", "config"],
  [
    "the database refuses a check",
    { store: { hasActiveWallet: () => Promise.reject(new StoreError("PGRST301")) } },
    500,
    "INTERNAL",
    "db_PGRST301",
  ],
];

for (const [name, options, status, code, cause] of REFUSED) {
  Deno.test(`refused, AI not called: ${name}`, async () => {
    const r = await run(options);
    assertEquals([r.status, r.body], [status, { code }]);
    assertEquals(r.logs, [{ code, ms: 0, ...(cause ? { cause } : {}) }] as LogEntry[]);
    assertEquals([r.extractCalls.length, r.saved.length], [0, 0]);
  });
}

Deno.test("29 reads today is still allowed", async () => {
  assertEquals((await run({ store: count(29) })).status, 200);
});

Deno.test("an image of exactly 4 MB is allowed, one byte more is not", async () => {
  const base64 = (bytes: number) => {
    const rest = bytes % 3;
    return "AAAA".repeat(Math.floor(bytes / 3)) + ["", "AA==", "AAA="][rest];
  };
  assertEquals((await run({ body: { image_base64: base64(MAX_IMAGE_BYTES) } })).status, 200);
  const r = await run({ body: { image_base64: base64(MAX_IMAGE_BYTES + 1) } });
  assertEquals([r.status, r.body], [413, { code: "IMAGE_TOO_LARGE" }]);
  assertEquals(r.extractCalls.length, 0);
});

Deno.test("a body that says it is too large is not read", async () => {
  const r = await run({ headers: { "content-length": "6291457" } });
  assertEquals([r.status, r.body], [413, { code: "IMAGE_TOO_LARGE" }]);
  assertEquals(r.bodyUsed, false);
});

const http = (status: number) => new ExtractError("text", "http", status);
const AI_ERRORS: [unknown, number, string, string][] = [
  [new ExtractError("text", "network"), 503, "AI_BUSY", "ai_network"],
  [http(429), 503, "AI_BUSY", "ai_http_429"],
  [http(503), 503, "AI_BUSY", "ai_http_503"],
  [new ExtractError("text", "quota", 429), 503, "AI_QUOTA", "ai_quota"],
  [new ExtractError("text", "output"), 502, "AI_FAILED", "ai_output"],
  [http(413), 502, "AI_FAILED", "ai_http_413"],
  [http(401), 500, "INTERNAL", "ai_http_401"],
  [http(403), 500, "INTERNAL", "ai_http_403"],
  [http(404), 500, "INTERNAL", "ai_http_404"],
  [new Error("Warung Sari"), 500, "INTERNAL", "unexpected"],
];

for (const [extractError, status, code, cause] of AI_ERRORS) {
  Deno.test(`AI error ${cause} answers ${code}`, async () => {
    const r = await run({ extractError });
    assertEquals([r.status, r.body], [status, { code }]);
    assertEquals(r.logs, [{ code, ms: 0, cause }] as LogEntry[]);
    assertEquals(r.saved, []);
  });
}

Deno.test("a read that cannot be stored is an error, with its tokens in the log", async () => {
  const r = await run({
    store: { saveExtraction: () => Promise.reject(new StoreError("42501")) },
  });
  assertEquals([r.status, r.body], [500, { code: "INTERNAL" }]);
  assertEquals(r.logs, [{ code: "INTERNAL", ms: 0, tokens: USAGE, cause: "db_42501" }]);
});

Deno.test("the text of an unexpected error is not logged", async () => {
  const r = await run({
    store: { saveExtraction: () => Promise.reject(new Error("Warung Sari")) },
  });
  assertEquals([r.status, r.body], [500, { code: "INTERNAL" }]);
  assertEquals(r.logs, [{ code: "INTERNAL", ms: 0, tokens: USAGE, cause: "unexpected" }]);
});

Deno.test("the same receipt two minutes earlier: possible duplicate", async () => {
  const nearCalls: [string, number][] = [];
  const r = await run({
    store: {
      paymentsNear: (at, total) => {
        nearCalls.push([at.toISOString(), total]);
        return Promise.resolve([{
          total: 92900,
          occurred_at: "2026-12-23T05:36:00+00:00",
        }]);
      },
    },
  });
  assertEquals(nearCalls, [["2026-12-23T05:38:00.000Z", 92900]]);
  assertEquals(r.body.warnings, ["TOTAL_MISMATCH", "POSSIBLE_DUPLICATE"]);
});

Deno.test("a failed duplicate check does not throw the read away", async () => {
  const r = await run({
    store: { paymentsNear: () => Promise.reject(new StoreError("57014")) },
  });
  assertEquals([r.status, r.body.warnings], [200, ["TOTAL_MISMATCH"]]);
  assertEquals(r.saved.length, 1);
  assertEquals(r.logs, [{ code: "OK", ms: 0, tokens: USAGE, cause: "db_57014" }]);
});

for (const field of ["occurred_at", "total"] as const) {
  Deno.test(`no ${field}: not compared by time, still a draft`, async () => {
    const r = await run({ raw: { ...WARUNG_SARI, [field]: null } });
    assertEquals([r.status, r.body.draft[field]], [200, null]);
    assertEquals(r.nearCalls, []);
  });
}

Deno.test("a document that is not a receipt is an answer, not an error", async () => {
  const r = await run({ raw: { ...WARUNG_SARI, doc_type: "unknown" } });
  assertEquals([r.status, r.body.warnings], [200, ["UNSUPPORTED_DOCUMENT"]]);
  assertEquals(r.saved.map((row) => row.doc_type), ["unknown"]);
});

Deno.test("a full account number leaves the function nowhere", async () => {
  const r = await run({ raw: TO_BUDI });
  assertEquals(r.status, 200);
  assertEquals(JSON.stringify([r.body, r.saved, r.logs]).includes("1234567890"), false);
  assertEquals(r.body.draft.transfer.to_account, "••••7890");
  assertEquals(r.saved[0].raw_json, r.body.draft);
});

Deno.test("a proof asks for its number without spaces, a receipt never does", async () => {
  const bca = await run({ raw: TO_BUDI });
  assertEquals([bca.status, bca.body.warnings], [200, []]);
  assertEquals(bca.referenceCalls, ["2612231240"]);
  const qris = { ...TO_BUDI, doc_type: "qris_payment", transfer: {} };
  assertEquals((await run({ raw: qris })).referenceCalls, ["2612231240"]);

  const receipt = { ...WARUNG_SARI, reference_no: "INV-1" };
  assertEquals((await run({ raw: receipt })).referenceCalls, []);
});

Deno.test("a proof without a number is still an answer", async () => {
  const r = await run({ raw: { ...TO_BUDI, reference_no: null } });
  assertEquals([r.status, r.referenceCalls], [200, []]);
});

Deno.test("already recorded is an answer, not an error", async () => {
  const r = await run({
    raw: TO_BUDI,
    store: { totalsWithReference: () => Promise.resolve([250000]) },
  });
  assertEquals([r.status, r.body.warnings], [200, ["ALREADY_RECORDED"]]);
  assertEquals(r.saved[0].warnings, ["ALREADY_RECORDED"]);
});

Deno.test("when one duplicate check fails, the other still counts", async () => {
  const down = () => Promise.reject(new StoreError("57014"));
  const recorded = await run({
    raw: TO_BUDI,
    store: { paymentsNear: down, totalsWithReference: () => Promise.resolve([250000]) },
  });
  const near = [{ total: 250000, occurred_at: "2026-12-23T05:36:00+00:00" }];
  const possible = await run({
    raw: TO_BUDI,
    store: { totalsWithReference: down, paymentsNear: () => Promise.resolve(near) },
  });
  assertEquals([recorded.status, recorded.body.warnings], [200, ["ALREADY_RECORDED"]]);
  assertEquals([possible.status, possible.body.warnings], [200, ["POSSIBLE_DUPLICATE"]]);
  for (const r of [recorded, possible]) {
    assertEquals(r.logs, [{ code: "OK", ms: 0, tokens: USAGE, cause: "db_57014" }]);
  }
});
