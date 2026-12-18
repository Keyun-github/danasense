import { assertAlmostEquals, assertEquals, assertStringIncludes, assertThrows } from "@std/assert";
import { summarize } from "./metrics.ts";
import { costUsd, formatReport, parseArgs, parseCandidates, percentile } from "./report.ts";

Deno.test("parseCandidates: model with optional thinking level", () => {
  assertEquals(parseCandidates("gemini-helium:minimal, gemini-4-neon"), [
    { model: "gemini-helium", thinkingLevel: "minimal", label: "gemini-helium:minimal" },
    { model: "gemini-4-neon", thinkingLevel: undefined, label: "gemini-4-neon" },
  ]);
  assertThrows(() => parseCandidates("gemini-helium:turbo"), Error, "turbo");
});

Deno.test("parseArgs: defaults and flags", () => {
  const d = parseArgs([]);
  assertEquals(d.hint, "auto");
  assertEquals(d.candidates.map((c) => c.model), ["gemini-helium", "gemini-3.5-flash-lite"]);
  assertEquals(d.includeUnverified, false);

  const o = parseArgs([
    "--models",
    "gemini-4-neon:low",
    "--hint",
    "typed",
    "--limit",
    "5",
    "--only",
    "receipt",
    "--include-unverified",
  ]);
  assertEquals(o.candidates[0].thinkingLevel, "low");
  assertEquals(o.hint, "typed");
  assertEquals(o.limit, 5);
  assertEquals(o.only, "receipt");
  assertEquals(o.includeUnverified, true);
});

Deno.test("parseArgs: ignores the -- separator that deno task passes through", () => {
  const o = parseArgs(["--", "--include-unverified", "--concurrency", "1"]);
  assertEquals(o.includeUnverified, true);
  assertEquals(o.concurrency, 1);
});

Deno.test("parseArgs: rejects bad input", () => {
  assertThrows(() => parseArgs(["--limit", "0"]));
  assertThrows(() => parseArgs(["--hint", "x"]));
  assertThrows(() => parseArgs(["--only", "invoice"]));
  assertThrows(() => parseArgs(["--models"]));
  assertThrows(() => parseArgs(["--wat"]));
});

Deno.test("costUsd: thought tokens are billed as output", () => {
  const usage = { input: 1_000_000, output: 100_000, thought: 100_000, cached: 0 };
  assertAlmostEquals(costUsd("gemini-helium", usage)!, 1.5 + 0.2 * 7.5);
  assertEquals(costUsd("some-new-model", usage), null);
});

Deno.test("percentile", () => {
  assertEquals(percentile([], 50), null);
  assertEquals(percentile([3, 1, 2, 4], 50), 2);
  assertEquals(percentile([3, 1, 2, 4], 95), 4);
});

Deno.test("formatReport shows D7 verdict and per-type totals", () => {
  const overall = summarize([{
    doc_type: true,
    total: true,
    occurred_at: true,
    merchant: true,
    reference_no: null,
    items: { tp: 9, fp: 1, fn: 0 },
    total_validation_passed: true,
  }]);
  const md = formatReport(
    [{
      candidate: {
        model: "gemini-helium",
        thinkingLevel: "minimal",
        label: "gemini-helium:minimal",
      },
      overall,
      byDocType: { receipt: overall },
      usage: { avgInput: 1500, avgOutput: 400, avgThought: 0, avgCostUsd: 0.00525 },
      latencyMs: { p50: 2100, p95: 4000 },
    }],
    { date: "2026-12-19 10:00 UTC", promptVersion: "v1", hint: "auto", documents: 1 },
  );
  assertStringIncludes(md, "| `gemini-helium:minimal` | ✅ | 100.0% (1/1) |");
  assertStringIncludes(md, "$0.0053");
  assertStringIncludes(md, "| Model | receipt |");
});
