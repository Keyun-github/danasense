// Evaluates Gemini extraction against the ground truth in tools/eval/dataset.
// Usage: deno task eval -- --help
//
// The dataset and tools/eval/out contain personal data and are git-ignored.
// The API key is read from the environment only and never printed.

import { encodeBase64 } from "@std/encoding/base64";
import { extractWithGemini } from "../../supabase/functions/extract-document/gemini.ts";
import {
  ExtractError,
  type TokenUsage,
} from "../../supabase/functions/extract-document/provider.ts";
import { normalizeDraft } from "../../supabase/functions/extract-document/normalize.ts";
import { PROMPT_VERSION } from "../../supabase/functions/extract-document/prompt.ts";
import type { DocTypeHint, Draft } from "../../supabase/functions/extract-document/schema.ts";
import { validateDraft } from "../../supabase/functions/extract-document/validate.ts";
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

interface DocResult {
  id: string;
  doc_type: string;
  draft: Draft | null;
  warnings: string[];
  score: DocScore;
  usage: TokenUsage | null;
  latencyMs: number | null;
  error: string | null;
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

async function runCandidate(
  candidate: Candidate,
  entries: DatasetEntry[],
  opts: EvalOptions,
  apiKey: string,
): Promise<{ result: CandidateResult; docs: DocResult[] }> {
  let done = 0;
  const docs = await pool(
    entries,
    concurrencyFor(candidate, opts),
    async (entry): Promise<DocResult> => {
      const hint: DocTypeHint = opts.hint === "typed" ? entry.truth.doc_type : "auto";
      const imageBase64 = encodeBase64(await Deno.readFile(entry.imagePath));
      const started = performance.now();
      let draft: Draft | null = null;
      let usage: TokenUsage | null = null;
      let error: string | null = null;
      try {
        const res = await extractWithGemini({
          apiKey,
          model: candidate.model,
          level: candidate.level,
          imageBase64,
          mimeType: entry.mimeType,
          docTypeHint: hint,
          // Free-tier keys allow ~5 requests/minute; keep retrying with the API's suggested wait.
          maxRetries: 6,
        });
        draft = normalizeDraft(res.raw);
        usage = res.usage;
      } catch (e) {
        error = e instanceof ExtractError ? e.message : `Unexpected: ${(e as Error).message}`;
      }
      const latencyMs = error ? null : performance.now() - started;
      const warnings = draft ? validateDraft(draft, { now: new Date() }) : [];
      done++;
      console.error(
        `  [${candidate.label}] ${done}/${entries.length} ${entry.id}${error ? " ✗" : ""}`,
      );
      return {
        id: entry.id,
        doc_type: entry.truth.doc_type,
        draft,
        warnings,
        score: scoreDocument(draft, entry.truth, warnings),
        usage,
        latencyMs,
        error,
      };
    },
  );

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

  const latencies = ok.map((d) => d.latencyMs!);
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
      stopped: null,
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

  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) {
    console.error(
      "GEMINI_API_KEY belum di-set. Jalankan: export GEMINI_API_KEY=... (jangan simpan di file)",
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

  let entries = load.entries;
  if (opts.only) entries = entries.filter((e) => e.truth.doc_type === opts.only);
  if (opts.limit) entries = entries.slice(0, opts.limit);
  if (entries.length === 0) {
    console.error("Tidak ada dokumen untuk dievaluasi.");
    return 1;
  }

  const results: CandidateResult[] = [];
  const allDocs: Record<string, DocResult[]> = {};
  for (const candidate of opts.candidates) {
    console.error(`Menjalankan ${candidate.label} pada ${entries.length} dokumen…`);
    const { result, docs } = await runCandidate(candidate, entries, opts, apiKey);
    results.push(result);
    allDocs[candidate.label] = docs;
  }

  const stamp = new Date().toISOString().replace(/[:.]/g, "-");
  const report = formatReport(results, {
    date: new Date().toISOString().slice(0, 16).replace("T", " ") + " UTC",
    promptVersion: PROMPT_VERSION,
    hint: opts.hint,
    documents: entries.length,
    skipped: [],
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
