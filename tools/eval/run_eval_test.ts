import { assertEquals } from "@std/assert";
import type { extractDocument } from "../../supabase/functions/extract-document/extract.ts";
import {
  ExtractError,
  parseModelSpec,
} from "../../supabase/functions/extract-document/provider.ts";
import { parseArgs } from "./report.ts";
import {
  loadDataset,
  runCandidate,
  type RunDeps,
  selectEntries,
  selectRunnable,
} from "./run_eval.ts";

const valid = (verified: boolean, total = 25000) =>
  JSON.stringify({
    doc_type: "qris_payment",
    merchant_or_party: "Warung",
    occurred_at: "2026-12-18T12:00",
    total,
    reference_no: "QR1",
    items: [],
    verified,
  });

Deno.test("loadDataset pairs images with ground truth and reports problems", async () => {
  const dir = await Deno.makeTempDir();
  try {
    await Deno.writeFile(`${dir}/a.jpg`, new Uint8Array([1]));
    await Deno.writeTextFile(`${dir}/a.json`, valid(true));
    await Deno.writeFile(`${dir}/b.PNG`, new Uint8Array([1]));
    await Deno.writeTextFile(`${dir}/b.json`, valid(false));
    await Deno.writeFile(`${dir}/c.jpeg`, new Uint8Array([1])); // no ground truth
    await Deno.writeFile(`${dir}/d.jpg`, new Uint8Array([1]));
    await Deno.writeTextFile(`${dir}/d.json`, "{ broken");
    await Deno.writeTextFile(`${dir}/e.json`, valid(true)); // no image
    await Deno.writeTextFile(`${dir}/.DS_Store`, "");

    const strict = await loadDataset(dir, false);
    assertEquals(strict.entries.map((e) => [e.id, e.mimeType]), [["a", "image/jpeg"]]);
    assertEquals(strict.skippedUnverified, 1);
    assertEquals(strict.problems.length, 3);
    assertEquals(strict.problems[0], "c: belum ada ground truth (c.json)");

    const loose = await loadDataset(dir, true);
    assertEquals(loose.entries.map((e) => [e.id, e.mimeType]), [["a", "image/jpeg"], [
      "b",
      "image/png",
    ]]);
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
});

Deno.test("selectRunnable skips candidates without a key", () => {
  const { candidates } = parseArgs([]);
  const env: Record<string, string> = { GEMINI_API_KEY: "g-key" };
  const { runnable, skipped } = selectRunnable(candidates, (name) => env[name]);
  assertEquals(runnable.map((r) => [r.candidate.label, r.apiKey]), [
    ["gemini-3.5-flash-lite:minimal", "g-key"],
  ]);
  assertEquals(skipped, ["groq/qwen/qwen3.8-27b:none (GROQ_API_KEY belum di-set)"]);
});

Deno.test("selectEntries reports why a selection cannot decide D7", () => {
  const entry = (id: string, doc_type: "receipt" | "qris_payment", verified = true) => ({
    id,
    imagePath: `${id}.jpg`,
    mimeType: "image/jpeg",
    truth: { ...JSON.parse(valid(verified)), doc_type },
  });
  const all = [entry("a", "qris_payment"), entry("b", "receipt"), entry("c", "receipt")];
  const select = (args: string[], entries = all) => {
    const s = selectEntries(entries, parseArgs(args));
    return [s.entries.map((e) => e.id).join(""), s.partial];
  };

  assertEquals(select([]), ["abc", []]);
  assertEquals(select(["--limit", "2"]), ["ab", ["--limit 2"]]);
  assertEquals(select(["--only", "receipt"]), ["bc", ["--only receipt"]]);
  // A limit or filter that leaves nothing out is still a full run.
  assertEquals(select(["--limit", "3"]), ["abc", []]);
  assertEquals(select(["--only", "receipt"], all.slice(1)), ["bc", []]);

  const mixed = [...all, entry("d", "receipt", false)];
  assertEquals(select(["--include-unverified"], mixed), ["abcd", [
    "1 dokumen belum diverifikasi",
  ]]);
  assertEquals(select(["--include-unverified"]), ["abc", []]);
});

// --- runCandidate: cache, quota stop, re-scoring -------------------------------------------

const API_KEY = "secret-test-key";
const qrisRaw = (total = 25000) => ({
  doc_type: "qris_payment",
  merchant_or_party: "Warung",
  occurred_at: "2026-12-18T12:00:00",
  currency: "IDR",
  items: [],
  discount: 0,
  tax: 0,
  service_charge: 0,
  rounding: 0,
  admin_fee: 0,
  total,
  reference_no: "QR1",
  payment_app: "GoPay",
  transfer: {
    bca_format: null,
    to_account: null,
    to_name: null,
    to_bank: null,
    note: null,
    transfer_service: null,
    status: null,
  },
  field_confidence: { total: 1, items: 1, occurred_at: 1, reference_no: 1 },
});

type Behavior = "ok" | "quota" | "output" | "network";

/** Fake extractDocument: behavior per document, keyed by the image's first byte. */
function fakeExtract(behaviors: Record<string, Behavior>, calls: string[]) {
  return ((_spec, req) => {
    const id = String.fromCharCode(atob(req.imageBase64).charCodeAt(0));
    calls.push(id);
    switch (behaviors[id] ?? "ok") {
      case "quota":
        return Promise.reject(new ExtractError("Gemini HTTP 429: per day", "quota", 429));
      case "output":
        return Promise.reject(new ExtractError("Model output is not valid JSON", "output"));
      case "network":
        return Promise.reject(new ExtractError("Network error: reset", "network"));
      default:
        return Promise.resolve({
          raw: qrisRaw(),
          usage: { input: 1000, output: 200, thought: 0, cached: 0 },
          responseId: null,
        });
    }
  }) as typeof extractDocument;
}

async function withDataset(fn: (dir: string, deps: RunDeps) => Promise<void>) {
  const dir = await Deno.makeTempDir();
  try {
    await Deno.mkdir(`${dir}/data`);
    for (const id of ["a", "b", "c"]) {
      // First byte of the "image" names the document for fakeExtract.
      await Deno.writeFile(`${dir}/data/${id}.jpg`, new TextEncoder().encode(id));
      await Deno.writeTextFile(`${dir}/data/${id}.json`, valid(true));
    }
    await fn(dir, {
      extract: fakeExtract({}, []),
      cacheDir: `${dir}/cache`,
      now: () => new Date("2026-12-18T12:00:00Z"),
    });
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
}

const rc = { candidate: parseModelSpec("gemini-3.5-flash-lite:minimal"), apiKey: API_KEY };
const sequential = parseArgs(["--concurrency", "1"]);

Deno.test("runCandidate caches results; second run uses them; --fresh calls again", async () => {
  await withDataset(async (dir, deps) => {
    const { entries } = await loadDataset(`${dir}/data`, false);
    const calls: string[] = [];
    const run = (fresh: boolean) =>
      runCandidate(rc, entries, { ...sequential, fresh }, {
        ...deps,
        extract: fakeExtract({}, calls),
      });

    const first = await run(false);
    assertEquals(calls.length, 3);
    assertEquals(first.docs.map((d) => d.score.total), [true, true, true]);

    const second = await run(false);
    assertEquals(calls.length, 3);
    assertEquals(second.docs.map((d) => d.fromCache), [true, true, true]);
    assertEquals(second.docs.map((d) => d.score.total), [true, true, true]);
    assertEquals(second.result.completed, 3);

    await run(true);
    assertEquals(calls.length, 6);

    for (const file of Deno.readDirSync(deps.cacheDir)) {
      const text = await Deno.readTextFile(`${deps.cacheDir}/${file.name}`);
      assertEquals(text.includes(API_KEY), false);
    }
  });
});

Deno.test("runCandidate stops a candidate when the daily quota runs out", async () => {
  await withDataset(async (dir, deps) => {
    const { entries } = await loadDataset(`${dir}/data`, false);
    const calls: string[] = [];
    const stopped = await runCandidate(rc, entries, sequential, {
      ...deps,
      extract: fakeExtract({ b: "quota" }, calls),
    });
    assertEquals(calls, ["a", "b"]); // c is never requested
    assertEquals(stopped.result.planned, 3);
    assertEquals(stopped.result.completed, 1);
    assertEquals(stopped.result.stopped !== null, true);

    const nextDay: string[] = [];
    const resumed = await runCandidate(rc, entries, sequential, {
      ...deps,
      extract: fakeExtract({}, nextDay),
    });
    assertEquals(nextDay, ["b", "c"]); // a comes from the cache
    assertEquals(resumed.result.completed, 3);
    assertEquals(resumed.result.stopped, null);
  });
});

Deno.test("runCandidate caches broken model output; network failures stay pending", async () => {
  await withDataset(async (dir, deps) => {
    const { entries } = await loadDataset(`${dir}/data`, false);
    const first = await runCandidate(rc, entries, sequential, {
      ...deps,
      extract: fakeExtract({ a: "output", b: "network" }, []),
    });
    // a: the model answered badly -> scored wrong. b: no answer at all -> not scored yet.
    assertEquals(first.result.completed, 2);
    assertEquals(first.result.overall.errors, 1);
    assertEquals(first.result.failures, [{ id: "b", error: "Network error: reset" }]);
    assertEquals(first.docs.map((d) => d.id), ["a", "c"]);

    const calls: string[] = [];
    const second = await runCandidate(rc, entries, sequential, {
      ...deps,
      extract: fakeExtract({}, calls),
    });
    assertEquals(calls, ["b"]);
    assertEquals(second.result.completed, 3);
    assertEquals(second.result.failures, []);
    assertEquals(second.docs.find((d) => d.id === "a")!.error, "Model output is not valid JSON");
  });
});

Deno.test("cached output is re-scored against edited ground truth", async () => {
  await withDataset(async (dir, deps) => {
    const before = await loadDataset(`${dir}/data`, false);
    const first = await runCandidate(rc, before.entries, sequential, deps);
    assertEquals(first.docs.find((d) => d.id === "a")!.score.total, true);

    await Deno.writeTextFile(`${dir}/data/a.json`, valid(true, 26000));
    const after = await loadDataset(`${dir}/data`, false);
    const calls: string[] = [];
    const second = await runCandidate(rc, after.entries, sequential, {
      ...deps,
      extract: fakeExtract({}, calls),
    });
    assertEquals(calls, []);
    assertEquals(second.docs.find((d) => d.id === "a")!.score.total, false);
  });
});
