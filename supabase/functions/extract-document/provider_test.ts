import { assertEquals, assertRejects, assertThrows } from "@std/assert";
import {
  ExtractError,
  httpError,
  MAX_RETRY_WAIT_MS,
  parseJsonOutput,
  parseModelSpec,
  retryAfterMs,
  withRetries,
} from "./provider.ts";
import {
  GEMINI_PER_DAY_BODY,
  GEMINI_PER_MINUTE_BODY,
  GROQ_PER_DAY_BODY,
  GROQ_PER_MINUTE_BODY,
} from "./test_fixtures.ts";

Deno.test("parseModelSpec: Gemini without prefix", () => {
  assertEquals(parseModelSpec("gemini-3.5-flash-lite:minimal"), {
    provider: "gemini",
    model: "gemini-3.5-flash-lite",
    level: "minimal",
    label: "gemini-3.5-flash-lite:minimal",
  });
  assertEquals(parseModelSpec("gemini-helium").level, undefined);
  const prefixed = parseModelSpec("gemini/gemini-helium:low");
  assertEquals([prefixed.provider, prefixed.model, prefixed.level], [
    "gemini",
    "gemini-helium",
    "low",
  ]);
});

Deno.test("parseModelSpec: Groq ids keep their slash", () => {
  assertEquals(parseModelSpec(" groq/qwen/qwen3.8-27b:none "), {
    provider: "groq",
    model: "qwen/qwen3.8-27b",
    level: "none",
    label: "groq/qwen/qwen3.8-27b:none",
  });
});

Deno.test("parseModelSpec: rejects bad specs", () => {
  assertThrows(() => parseModelSpec("groq/qwen/qwen3.8-27b:minimal"), Error, "minimal");
  assertThrows(() => parseModelSpec("gemini-helium:none"), Error, "none");
  assertThrows(() => parseModelSpec(""));
  assertThrows(() => parseModelSpec("groq/"));
});

Deno.test("retryAfterMs reads header and body", () => {
  assertEquals(retryAfterMs("3", ""), 3000);
  assertEquals(retryAfterMs(null, "Please retry in 14s"), 14_000);
  assertEquals(retryAfterMs(null, "Please try again in 7m12.5s"), 432_500);
  assertEquals(retryAfterMs(null, "Please retry in 41m3s"), 2_463_000);
  assertEquals(retryAfterMs(null, "busy"), null);
});

Deno.test("httpError classifies 429s", () => {
  const perMinute = httpError("Gemini", 429, GEMINI_PER_MINUTE_BODY, null);
  assertEquals([perMinute.kind, perMinute.retryable, perMinute.retryAfterMs], [
    "http",
    true,
    14_000,
  ]);

  const perDay = httpError("Gemini", 429, GEMINI_PER_DAY_BODY, null);
  assertEquals([perDay.kind, perDay.retryable], ["quota", false]);

  assertEquals(httpError("Groq", 429, GROQ_PER_DAY_BODY, null).kind, "quota");

  const tpm = httpError("Groq", 429, GROQ_PER_MINUTE_BODY, "20");
  assertEquals([tpm.kind, tpm.retryable, tpm.retryAfterMs], ["http", true, 20_000]);

  const longWait = httpError("Groq", 429, "slow down", "3600");
  assertEquals(longWait.kind, "quota");
  assertEquals(longWait.retryAfterMs! > MAX_RETRY_WAIT_MS, true);

  const busy = httpError("Gemini", 503, "busy", null);
  assertEquals([busy.kind, busy.retryable, busy.status], ["http", true, 503]);
  const bad = httpError("Gemini", 400, "bad schema", null);
  assertEquals([bad.kind, bad.retryable], ["http", false]);
  assertEquals(bad.message, "Gemini HTTP 400: bad schema");
});

Deno.test("parseJsonOutput", () => {
  assertEquals(parseJsonOutput('{"a":1}'), { a: 1 });
  const error = assertThrows(() => parseJsonOutput("hello"), ExtractError, "not valid JSON");
  assertEquals(error.kind, "output");
});

/** Fails with a 429 asking for `waitMs`, then succeeds. */
function busyOnce(waitMs: number) {
  const seen = { calls: 0, waits: [] as number[] };
  const attempt = () =>
    ++seen.calls === 1
      ? Promise.reject(new ExtractError("busy", "http", 429, waitMs))
      : Promise.resolve("ok");
  const sleep = (ms: number) => {
    seen.waits.push(ms);
    return Promise.resolve();
  };
  return { seen, attempt, sleep };
}

Deno.test("withRetries: a wait longer than the limit is not started", async () => {
  const { seen, attempt, sleep } = busyOnce(19_500);
  const error = await assertRejects(() => withRetries(attempt, 1, sleep, 10_000), ExtractError);
  assertEquals([seen.calls, seen.waits, error.status], [1, [], 429]);
});

Deno.test("withRetries: a wait within the limit is used", async () => {
  const { seen, attempt, sleep } = busyOnce(3_000);
  assertEquals(await withRetries(attempt, 1, sleep, 10_000), "ok");
  assertEquals([seen.calls, seen.waits], [2, [3_000]]);
});
