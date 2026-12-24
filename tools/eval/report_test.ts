import { assertAlmostEquals, assertEquals, assertStringIncludes, assertThrows } from "@std/assert";
import { summarize } from "./metrics.ts";
import {
  type CandidateResult,
  concurrencyFor,
  costUsd,
  formatReport,
  parseArgs,
  parseCandidates,
  percentile,
} from "./report.ts";

Deno.test("parseCandidates: provider prefixes and levels", () => {
  assertEquals(parseCandidates("gemini-3.5-flash-lite:minimal, groq/qwen/qwen3.8-27b:none"), [
    {
      provider: "gemini",
      model: "gemini-3.5-flash-lite",
      level: "minimal",
      label: "gemini-3.5-flash-lite:minimal",
    },
    {
      provider: "groq",
      model: "qwen/qwen3.8-27b",
      level: "none",
      label: "groq/qwen/qwen3.8-27b:none",
    },
  ]);
  assertThrows(() => parseCandidates("gemini-helium:turbo"), Error, "turbo");
});

Deno.test("parseArgs: defaults and flags", () => {
  const d = parseArgs([]);
  assertEquals(d.hint, "auto");
  assertEquals(d.candidates.map((c) => c.provider), ["gemini", "groq"]);
  assertEquals(d.candidates.map((c) => c.model), ["gemini-3.5-flash-lite", "qwen/qwen3.8-27b"]);
  assertEquals(d.includeUnverified, false);
  assertEquals(d.fresh, false);
  assertEquals(d.concurrency, null);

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
    "--fresh",
  ]);
  assertEquals(o.candidates[0].level, "low");
  assertEquals(o.hint, "typed");
  assertEquals(o.limit, 5);
  assertEquals(o.only, "receipt");
  assertEquals(o.includeUnverified, true);
  assertEquals(o.fresh, true);
});

Deno.test("concurrencyFor: provider default unless overridden", () => {
  const d = parseArgs([]);
  assertEquals(d.candidates.map((c) => concurrencyFor(c, d)), [3, 1]);
  const o = parseArgs(["--concurrency", "2"]);
  assertEquals(o.candidates.map((c) => concurrencyFor(c, o)), [2, 2]);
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

Deno.test("costUsd: Groq Qwen priced", () => {
  const usage = { input: 1_000_000, output: 0, thought: 0, cached: 0 };
  assertAlmostEquals(costUsd("qwen/qwen3.8-27b", usage)!, 0.8);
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
    admin_fee: true,
    items: { tp: 9, fp: 1, fn: 0 },
    total_validation_passed: true,
  }]);
  const md = formatReport(
    [{
      candidate: {
        provider: "gemini",
        model: "gemini-helium",
        level: "minimal",
        label: "gemini-helium:minimal",
      },
      overall,
      byDocType: { receipt: overall },
      usage: { avgInput: 1500, avgOutput: 400, avgThought: 0, avgCostUsd: 0.00525 },
      latencyMs: { p50: 2100, p95: 4000 },
      planned: 1,
      completed: 1,
      stopped: null,
      failures: [],
    }],
    {
      date: "2026-12-19 10:00 UTC",
      promptVersion: "v1",
      hint: "auto",
      documents: 1,
      skipped: [],
      partial: [],
      fresh: false,
    },
  );
  assertStringIncludes(md, "| `gemini-helium:minimal` | ✅ | 100.0% (1/1) |");
  assertStringIncludes(md, "| No. ref | Biaya admin | Error |");
  // No reference number in the document, one correct fee, no failed calls.
  assertStringIncludes(md, "| – | 100.0% (1/1) | 0 |");
  assertStringIncludes(md, "$0.0053");
  assertStringIncludes(md, "| Model | receipt |");
});

Deno.test("formatReport marks incomplete runs and explains how to resume", () => {
  const overall = summarize([{
    doc_type: true,
    total: true,
    occurred_at: true,
    merchant: true,
    reference_no: true,
    admin_fee: null,
    items: null,
    total_validation_passed: null,
  }]);
  const md = formatReport(
    [{
      candidate: {
        provider: "gemini",
        model: "gemini-3.5-flash-lite",
        level: "minimal",
        label: "gemini-3.5-flash-lite:minimal",
      },
      overall,
      byDocType: { qris_payment: overall },
      usage: { avgInput: 1500, avgOutput: 400, avgThought: 0, avgCostUsd: null },
      latencyMs: { p50: 2100, p95: 4000 },
      planned: 3,
      completed: 1,
      stopped: "kuota harian habis",
      failures: [],
    }],
    {
      date: "2026-12-19 10:00 UTC",
      promptVersion: "v1",
      hint: "auto",
      documents: 3,
      skipped: ["groq/qwen/qwen3.8-27b:none (GROQ_API_KEY belum di-set)"],
      partial: [],
      fresh: false,
    },
  );
  const row = md.split("\n").find((l) => l.startsWith("| `gemini-3.5-flash-lite:minimal` | "))!;
  assertStringIncludes(row, "| ⏳ |");
  assertEquals(row.includes("✅") || row.includes("❌"), false);
  assertStringIncludes(md, "1 dari 3 dokumen selesai (kuota harian habis)");
  assertStringIncludes(md, "Jalankan perintah yang sama besok");
  assertStringIncludes(md, "Dilewati: groq/qwen/qwen3.8-27b:none (GROQ_API_KEY belum di-set)");
});

function partialResult(over: Partial<CandidateResult>): CandidateResult {
  const overall = summarize([{
    doc_type: true,
    total: true,
    occurred_at: true,
    merchant: true,
    reference_no: true,
    admin_fee: null,
    items: null,
    total_validation_passed: null,
  }]);
  return {
    candidate: parseCandidates("groq/qwen/qwen3.8-27b:none")[0],
    overall,
    byDocType: { qris_payment: overall },
    usage: { avgInput: 3000, avgOutput: 300, avgThought: 0, avgCostUsd: 0.0036 },
    latencyMs: { p50: 1000, p95: 2000 },
    planned: 3,
    completed: 3,
    stopped: null,
    failures: [],
    ...over,
  };
}

const meta = (fresh: boolean, partial: string[] = []) => ({
  date: "2026-12-19 10:00 UTC",
  promptVersion: "v1",
  hint: "auto",
  documents: 3,
  skipped: [],
  partial,
  fresh,
});

Deno.test("formatReport: failed calls keep D7 pending and show the error", () => {
  const md = formatReport(
    [partialResult({ completed: 2, failures: [{ id: "b", error: "Groq HTTP 400: bad body" }] })],
    meta(false),
  );
  const row = md.split("\n").find((l) => l.startsWith("| `groq/qwen/qwen3.8-27b:none` | "))!;
  assertStringIncludes(row, "| ⏳ |");
  assertStringIncludes(md, "2 dari 3 dokumen selesai (1 dokumen gagal dipanggil)");
  assertStringIncludes(md, "Jalankan perintah yang sama lagi untuk melanjutkan");
  assertStringIncludes(md, "Groq HTTP 400: bad body");
});

Deno.test("formatReport: resume advice after --fresh drops --fresh", () => {
  const md = formatReport(
    [partialResult({ completed: 1, stopped: "kuota harian habis" })],
    meta(true),
  );
  assertStringIncludes(md, "Jalankan perintah yang sama tanpa `--fresh` besok untuk melanjutkan");
});

Deno.test("formatReport: a partial selection never shows a D7 verdict", () => {
  const rowOf = (md: string) =>
    md.split("\n").find((l) => l.startsWith("| `groq/qwen/qwen3.8-27b:none` | "))!;
  // Every selected document is correct, so a full run would be a pass.
  assertStringIncludes(rowOf(formatReport([partialResult({})], meta(false))), "| ✅ |");

  const md = formatReport([partialResult({})], meta(false, ["--limit 3", "1 belum diverifikasi"]));
  assertStringIncludes(rowOf(md), "| ⏳ |");
  assertStringIncludes(md, "D7 belum dinilai");
  assertStringIncludes(md, "--limit 3; 1 belum diverifikasi");
});
