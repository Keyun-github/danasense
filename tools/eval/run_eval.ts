// Evaluates document extraction (Gemini and/or Groq) against the ground truth
// in tools/eval/dataset. Usage: deno task eval -- --help
//
// The dataset and tools/eval/out (results + cache) contain personal data and
// are git-ignored. API keys are read from the environment only and never
// printed or cached. Answers are cached per document, so a run stopped by a
// daily quota resumes where it left off.

import { encodeBase64 } from "@std/encoding/base64";
import { API_KEY_ENV, extractDocument } from "../../supabase/functions/extract-document/extract.ts";
import {
  ExtractError,
  type TokenUsage,
} from "../../supabase/functions/extract-document/provider.ts";
import { normalizeDraft } from "../../supabase/functions/extract-document/normalize.ts";
import { PROMPT_VERSION } from "../../supabase/functions/extract-document/prompt.ts";
import type { DocTypeHint, Draft } from "../../supabase/functions/extract-document/schema.ts";
import { validateDraft } from "../../supabase/functions/extract-document/validate.ts";
import { CACHE_DIR, type CachedCall, cacheKey, readCache, writeCache } from "./cache.ts";
import {
  checkGroundTruth,
  type DocScore,
  type GroundTruth,
  scoreDocument,
  summarize,
} from "./metrics.ts";
import {
  type Candidate,
  type CandidateResult,
  concurrencyFor,
  costUsd,
  type EvalOptions,
  formatReport,
  parseArgs,
  percentile,
  USAGE,
} from "./report.ts";

const IMAGE_TYPES: Record<string, string> = {
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".png": "image/png",
  ".webp": "image/webp",
};

export interface DatasetEntry {
  id: string;
  imagePath: string;
  mimeType: string;
  truth: GroundTruth;
}

export interface DatasetLoad {
  entries: DatasetEntry[];
  /** Images without ground truth, invalid ground truth files, etc. */
  problems: string[];
  skippedUnverified: number;
}

/** Reads <id>.<image ext> + <id>.json pairs from a folder. */
export async function loadDataset(dir: string, includeUnverified: boolean): Promise<DatasetLoad> {
  const images = new Map<string, { path: string; mime: string }>();
  const truths = new Set<string>();
  for await (const entry of Deno.readDir(dir)) {
    if (!entry.isFile || entry.name.startsWith(".")) continue;
    const dot = entry.name.lastIndexOf(".");
    if (dot < 0) continue;
    const id = entry.name.slice(0, dot);
    const ext = entry.name.slice(dot).toLowerCase();
    if (ext === ".json") truths.add(id);
    else if (IMAGE_TYPES[ext]) {
      images.set(id, { path: `${dir}/${entry.name}`, mime: IMAGE_TYPES[ext] });
    }
  }

  const problems: string[] = [];
  const entries: DatasetEntry[] = [];
  let skippedUnverified = 0;
  for (const id of [...images.keys()].sort()) {
    if (!truths.has(id)) {
      problems.push(`${id}: belum ada ground truth (${id}.json)`);
      continue;
    }
    let parsed: unknown;
    try {
      parsed = JSON.parse(await Deno.readTextFile(`${dir}/${id}.json`));
    } catch (e) {
      problems.push(`${id}.json: JSON tidak valid (${(e as Error).message})`);
      continue;
    }
    const issues = checkGroundTruth(parsed);
    if (issues.length) {
      problems.push(`${id}.json: ${issues.join("; ")}`);
      continue;
    }
    const truth = parsed as GroundTruth;
    if (!truth.verified && !includeUnverified) {
      skippedUnverified++;
      continue;
    }
    const image = images.get(id)!;
    entries.push({ id, imagePath: image.path, mimeType: image.mime, truth });
  }
  for (const id of truths) {
    if (!images.has(id)) problems.push(`${id}.json: gambarnya tidak ada`);
  }
  return { entries, problems, skippedUnverified };
}

/**
 * Applies --only and --limit. `partial` lists why the selection cannot decide D7: documents
 * were left out, or some ground truth is not verified yet.
 */
export function selectEntries(
  all: DatasetEntry[],
  opts: EvalOptions,
): { entries: DatasetEntry[]; partial: string[] } {
  const partial: string[] = [];
  let entries = all;
  if (opts.only) {
    entries = entries.filter((e) => e.truth.doc_type === opts.only);
    if (entries.length < all.length) partial.push(`--only ${opts.only}`);
  }
  if (opts.limit && opts.limit < entries.length) {
    entries = entries.slice(0, opts.limit);
    partial.push(`--limit ${opts.limit}`);
  }
  const unverified = entries.filter((e) => !e.truth.verified).length;
  if (unverified) partial.push(`${unverified} dokumen belum diverifikasi`);
  return { entries, partial };
}

interface DocResult {
  id: string;
  doc_type: string;
  draft: Draft | null;
  warnings: string[];
  score: DocScore;
  usage: TokenUsage | null;
  latencyMs: number | null;
  error: string | null;
  /** Answer came from tools/eval/out/cache instead of a new API call. */
  fromCache: boolean;
}

async function pool<T, R>(items: T[], size: number, fn: (item: T) => Promise<R>): Promise<R[]> {
  const results: R[] = new Array(items.length);
  let next = 0;
  const workers = Array.from({ length: Math.min(size, items.length) }, async () => {
    while (next < items.length) {
      const i = next++;
      results[i] = await fn(items[i]);
    }
  });
  await Promise.all(workers);
  return results;
}

export interface RunnableCandidate {
  candidate: Candidate;
  apiKey: string;
}

/** Pairs each candidate with its provider's API key; candidates without one are skipped. */
export function selectRunnable(
  candidates: Candidate[],
  getEnv: (name: string) => string | undefined,
): { runnable: RunnableCandidate[]; skipped: string[] } {
  const runnable: RunnableCandidate[] = [];
  const skipped: string[] = [];
  for (const candidate of candidates) {
    const envName = API_KEY_ENV[candidate.provider];
    const apiKey = getEnv(envName);
    if (apiKey) runnable.push({ candidate, apiKey });
    else skipped.push(`${candidate.label} (${envName} belum di-set)`);
  }
  return { runnable, skipped };
}

export interface RunDeps {
  extract: typeof extractDocument;
  cacheDir: string;
  now: () => Date;
}

/**
 * Fresh API answer (cached), "quota" when the daily quota ran out, or `failed` when the call
 * got no answer at all (not cached; the next run tries the document again).
 */
async function callModel(
  rc: RunnableCandidate,
  entry: DatasetEntry,
  imageBytes: Uint8Array,
  hint: DocTypeHint,
  deps: RunDeps,
  key: string,
): Promise<CachedCall | "quota" | { failed: string }> {
  const started = performance.now();
  try {
    const res = await deps.extract(rc.candidate, {
      apiKey: rc.apiKey,
      imageBase64: encodeBase64(imageBytes),
      mimeType: entry.mimeType,
      docTypeHint: hint,
      // Free tiers allow a few requests per minute; keep retrying with the API's suggested wait.
      maxRetries: 6,
    });
    const call: CachedCall = {
      raw: res.raw,
      error: null,
      usage: res.usage,
      latencyMs: performance.now() - started,
      createdAt: new Date().toISOString(),
    };
    await writeCache(deps.cacheDir, key, call);
    return call;
  } catch (e) {
    if (e instanceof ExtractError && e.kind === "quota") return "quota";
    const error = e instanceof ExtractError ? e.message : `Unexpected: ${(e as Error).message}`;
    // A broken answer is the model's result: kept and scored wrong, so scores stay stable.
    if (e instanceof ExtractError && e.kind === "output") {
      const call: CachedCall = {
        raw: null,
        error,
        usage: null,
        latencyMs: null,
        createdAt: new Date().toISOString(),
      };
      await writeCache(deps.cacheDir, key, call);
      return call;
    }
    // No answer (network, HTTP, unexpected): not the model's fault, so not scored.
    return { failed: error };
  }
}

export async function runCandidate(
  rc: RunnableCandidate,
  entries: DatasetEntry[],
  opts: EvalOptions,
  deps: RunDeps,
): Promise<{ result: CandidateResult; docs: DocResult[] }> {
  const { candidate } = rc;
  let done = 0;
  let stopped: string | null = null;
  const failures: CandidateResult["failures"] = [];
  const settled = await pool(
    entries,
    concurrencyFor(candidate, opts),
    async (entry): Promise<DocResult | null> => {
      if (stopped) return null;
      const hint: DocTypeHint = opts.hint === "typed" ? entry.truth.doc_type : "auto";
      const imageBytes = await Deno.readFile(entry.imagePath);
      const key = await cacheKey(imageBytes, candidate, hint);
      const cached = opts.fresh ? null : await readCache(deps.cacheDir, key);
      const call = cached ?? await callModel(rc, entry, imageBytes, hint, deps, key);
      if (call === "quota") {
        stopped ??= "kuota harian habis";
        console.error(`  [${candidate.label}] ${entry.id}: kuota harian habis, berhenti`);
        return null;
      }
      if ("failed" in call) {
        failures.push({ id: entry.id, error: call.failed });
        console.error(`  [${candidate.label}] ${entry.id}: gagal, ${call.failed.slice(0, 200)}`);
        return null;
      }

      const draft = call.raw !== null ? normalizeDraft(call.raw) : null;
      const warnings = draft ? validateDraft(draft, { now: deps.now() }) : [];
      done++;
      const mark = cached ? " (cache)" : call.error ? " ✗" : "";
      console.error(`  [${candidate.label}] ${done}/${entries.length} ${entry.id}${mark}`);
      return {
        id: entry.id,
        doc_type: entry.truth.doc_type,
        draft,
        warnings,
        score: scoreDocument(draft, entry.truth, warnings),
        usage: call.usage,
        latencyMs: call.latencyMs,
        error: call.error,
        fromCache: cached !== null,
      };
    },
  );
  const docs = settled.filter((d): d is DocResult => d !== null);

  const ok = docs.filter((d) => d.usage !== null);
  const avg = (f: (u: TokenUsage) => number) =>
    ok.length ? ok.reduce((s, d) => s + f(d.usage!), 0) / ok.length : 0;
  const costs = ok.map((d) => costUsd(candidate.model, d.usage!));
  const errors = docs.filter((d) => d.error !== null).length;

  const byDocType: CandidateResult["byDocType"] = {};
  for (const type of new Set(docs.map((d) => d.doc_type))) {
    const subset = docs.filter((d) => d.doc_type === type);
    byDocType[type] = summarize(
      subset.map((d) => d.score),
      subset.filter((d) => d.error).length,
    );
  }

  const latencies = ok.map((d) => d.latencyMs).filter((ms): ms is number => ms !== null);
  return {
    docs,
    result: {
      candidate,
      overall: summarize(docs.map((d) => d.score), errors),
      byDocType,
      usage: {
        avgInput: avg((u) => u.input),
        avgOutput: avg((u) => u.output),
        avgThought: avg((u) => u.thought),
        avgCostUsd: costs.length && costs.every((c) => c !== null)
          ? (costs as number[]).reduce((s, c) => s + c, 0) / costs.length
          : null,
      },
      latencyMs: { p50: percentile(latencies, 50), p95: percentile(latencies, 95) },
      planned: entries.length,
      completed: docs.length,
      stopped,
      failures: failures.sort((a, b) => a.id.localeCompare(b.id)),
    },
  };
}

async function main(): Promise<number> {
  let opts: EvalOptions;
  try {
    opts = parseArgs(Deno.args);
  } catch (e) {
    console.error(`${(e as Error).message}\n\n${USAGE}`);
    return 2;
  }
  if (opts.help) {
    console.log(USAGE);
    return 0;
  }

  const { runnable, skipped } = selectRunnable(opts.candidates, (name) => Deno.env.get(name));
  for (const s of skipped) console.error(`! Dilewati: ${s}`);
  if (runnable.length === 0) {
    console.error(
      "Tidak ada kandidat yang bisa dijalankan. Set GEMINI_API_KEY dan/atau GROQ_API_KEY " +
        "(jangan simpan di file).",
    );
    return 2;
  }

  let load: DatasetLoad;
  try {
    load = await loadDataset(opts.dataset, opts.includeUnverified);
  } catch (e) {
    console.error(`Tidak bisa membaca dataset ${opts.dataset}: ${(e as Error).message}`);
    return 2;
  }
  for (const p of load.problems) console.error(`! ${p}`);
  if (load.skippedUnverified) {
    console.error(`! ${load.skippedUnverified} dokumen dilewati karena verified=false`);
  }

  const { entries, partial } = selectEntries(load.entries, opts);
  if (entries.length === 0) {
    console.error("Tidak ada dokumen untuk dievaluasi.");
    return 1;
  }

  const results: CandidateResult[] = [];
  const allDocs: Record<string, DocResult[]> = {};
  const deps: RunDeps = { extract: extractDocument, cacheDir: CACHE_DIR, now: () => new Date() };
  for (const rc of runnable) {
    console.error(`Menjalankan ${rc.candidate.label} pada ${entries.length} dokumen…`);
    const { result, docs } = await runCandidate(rc, entries, opts, deps);
    results.push(result);
    allDocs[rc.candidate.label] = docs;
  }

  const stamp = new Date().toISOString().replace(/[:.]/g, "-");
  const report = formatReport(results, {
    date: new Date().toISOString().slice(0, 16).replace("T", " ") + " UTC",
    promptVersion: PROMPT_VERSION,
    hint: opts.hint,
    documents: entries.length,
    skipped,
    partial,
    fresh: opts.fresh,
  });
  const outDir = `tools/eval/out/${stamp}`;
  await Deno.mkdir(outDir, { recursive: true });
  await Deno.writeTextFile(`${outDir}/summary.md`, report);
  await Deno.writeTextFile(
    `${outDir}/results.json`,
    JSON.stringify({ options: { ...opts }, results, documents: allDocs }, null, 2),
  );

  console.log(report);
  console.error(
    `Detail per dokumen: ${outDir}/results.json (berisi data pribadi, jangan di-commit)`,
  );
  return 0;
}

if (import.meta.main) Deno.exit(await main());
