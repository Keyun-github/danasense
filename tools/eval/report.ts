// Argument parsing, cost estimation and the Markdown report. Pure functions.

import type { ThinkingLevel } from "../../supabase/functions/extract-document/gemini.ts";
import type { TokenUsage } from "../../supabase/functions/extract-document/gemini.ts";
import { meetsTargets, type Summary, TARGETS } from "./metrics.ts";

/**
 * USD per 1M tokens, from https://aistudio.google.com/docs/choosing-a-model
 * (checked 2026-12-19). Thought tokens are billed as output.
 */
export const PRICES: Record<string, { input: number; output: number }> = {
  "gemini-helium": { input: 1.5, output: 7.5 },
  "gemini-3.5-flash-lite": { input: 0.3, output: 2.5 },
  "gemini-4-neon": { input: 3, output: 15 },
  "gemini-4-carbon": { input: 4, output: 20 },
};

/** Flash-class vs Flash-Lite-class, both at their cheapest thinking level. */
export const DEFAULT_CANDIDATES = "gemini-helium:minimal,gemini-3.5-flash-lite:minimal";

const THINKING_LEVELS = ["minimal", "low", "medium", "high", "xhigh"];

export interface Candidate {
  model: string;
  thinkingLevel?: ThinkingLevel;
  label: string;
}

export interface EvalOptions {
  candidates: Candidate[];
  hint: "auto" | "typed";
  limit: number | null;
  concurrency: number;
  includeUnverified: boolean;
  dataset: string;
  only: string | null;
  help: boolean;
}

export const USAGE = `Pemakaian: deno task eval -- [opsi]

  --models <daftar>        model[:thinking_level] dipisah koma
                           (default ${DEFAULT_CANDIDATES})
  --hint auto|typed        auto = model menebak jenis dokumen (default);
                           typed = pakai doc_type dari ground truth sebagai hint
  --only <doc_type>        hanya receipt | bca_transfer | qris_payment
  --limit <n>              hanya n dokumen pertama
  --concurrency <n>        panggilan paralel per model (default 3)
  --include-unverified     ikutkan ground truth yang belum diperiksa (verified=false)
  --dataset <folder>       default tools/eval/dataset

Butuh GEMINI_API_KEY di environment (jangan ditulis ke file).`;

export function parseCandidates(spec: string): Candidate[] {
  return spec.split(",").map((s) => s.trim()).filter(Boolean).map((s) => {
    const [model, level] = s.split(":");
    if (level !== undefined && !THINKING_LEVELS.includes(level)) {
      throw new Error(`thinking_level tidak dikenal: ${level}`);
    }
    return { model, thinkingLevel: level as ThinkingLevel | undefined, label: s };
  });
}

export function parseArgs(args: string[]): EvalOptions {
  const opts: EvalOptions = {
    candidates: parseCandidates(DEFAULT_CANDIDATES),
    hint: "auto",
    limit: null,
    concurrency: 3,
    includeUnverified: false,
    dataset: "tools/eval/dataset",
    only: null,
    help: false,
  };
  const value = (i: number, flag: string) => {
    const v = args[i + 1];
    if (v === undefined || v.startsWith("--")) throw new Error(`${flag} butuh nilai`);
    return v;
  };
  const positiveInt = (v: string, flag: string) => {
    const n = Number(v);
    if (!Number.isInteger(n) || n < 1) throw new Error(`${flag} harus bilangan bulat ≥ 1`);
    return n;
  };
  for (let i = 0; i < args.length; i++) {
    const flag = args[i];
    switch (flag) {
      case "--models":
        opts.candidates = parseCandidates(value(i++, flag));
        break;
      case "--hint": {
        const v = value(i++, flag);
        if (v !== "auto" && v !== "typed") throw new Error("--hint harus auto atau typed");
        opts.hint = v;
        break;
      }
      case "--only": {
        const v = value(i++, flag);
        if (!["receipt", "bca_transfer", "qris_payment"].includes(v)) {
          throw new Error("--only harus receipt, bca_transfer, atau qris_payment");
        }
        opts.only = v;
        break;
      }
      case "--limit":
        opts.limit = positiveInt(value(i++, flag), flag);
        break;
      case "--concurrency":
        opts.concurrency = positiveInt(value(i++, flag), flag);
        break;
      case "--include-unverified":
        opts.includeUnverified = true;
        break;
      case "--dataset":
        opts.dataset = value(i++, flag);
        break;
      case "--":
        // `deno task eval -- ...` forwards the separator itself.
        break;
      case "--help":
      case "-h":
        opts.help = true;
        break;
      default:
        throw new Error(`Opsi tidak dikenal: ${flag}`);
    }
  }
  if (opts.candidates.length === 0) throw new Error("--models kosong");
  return opts;
}

/** Estimated USD cost of one call; null when the model has no known price. */
export function costUsd(model: string, usage: TokenUsage): number | null {
  const price = PRICES[model];
  if (!price) return null;
  return (usage.input * price.input + (usage.output + usage.thought) * price.output) / 1_000_000;
}

export function percentile(values: number[], p: number): number | null {
  if (values.length === 0) return null;
  const sorted = [...values].sort((a, b) => a - b);
  const idx = Math.min(sorted.length - 1, Math.ceil((p / 100) * sorted.length) - 1);
  return sorted[Math.max(0, idx)];
}

export interface CandidateResult {
  candidate: Candidate;
  overall: Summary;
  byDocType: Record<string, Summary>;
  usage: { avgInput: number; avgOutput: number; avgThought: number; avgCostUsd: number | null };
  latencyMs: { p50: number | null; p95: number | null };
}

const pct = (r: number | null) => (r === null ? "–" : `${(r * 100).toFixed(1)}%`);
const frac = (f: { correct: number; total: number; rate: number | null }) =>
  f.total === 0 ? "–" : `${pct(f.rate)} (${f.correct}/${f.total})`;

export function formatReport(
  results: CandidateResult[],
  meta: { date: string; promptVersion: string; hint: string; documents: number },
): string {
  const lines: string[] = [];
  lines.push(`## Eval ${meta.date}`);
  lines.push("");
  lines.push(
    `Prompt \`${meta.promptVersion}\` · hint \`${meta.hint}\` · ${meta.documents} dokumen · ` +
      `target D7: total ≥ ${pct(TARGETS.totalAccuracy)}, F1 item ≥ ${pct(TARGETS.itemF1)}`,
  );
  lines.push("");
  lines.push(
    "| Model | D7 | Total | F1 item (P / R) | Lolos cek total | Jenis dok | Tanggal | Merchant | No. ref | Error | Token in/out/thought | Biaya/scan | Latensi p50 / p95 |",
  );
  lines.push("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |");
  for (const r of results) {
    const s = r.overall;
    const items = s.items.f1 === null
      ? "–"
      : `${pct(s.items.f1)} (${pct(s.items.precision)} / ${pct(s.items.recall)})`;
    const cost = r.usage.avgCostUsd === null ? "?" : `$${r.usage.avgCostUsd.toFixed(4)}`;
    const lat = (ms: number | null) => (ms === null ? "–" : `${(ms / 1000).toFixed(1)} s`);
    lines.push(
      `| \`${r.candidate.label}\` | ${meetsTargets(s) ? "✅" : "❌"} | ${
        frac(s.total)
      } | ${items} | ` +
        `${frac(s.total_validation)} | ${frac(s.doc_type)} | ${frac(s.occurred_at)} | ` +
        `${frac(s.merchant)} | ${frac(s.reference_no)} | ${s.errors} | ` +
        `${Math.round(r.usage.avgInput)} / ${Math.round(r.usage.avgOutput)} / ${
          Math.round(r.usage.avgThought)
        } | ${cost} | ${lat(r.latencyMs.p50)} / ${lat(r.latencyMs.p95)} |`,
    );
  }
  lines.push("");
  lines.push("Akurasi total per jenis dokumen:");
  lines.push("");
  const types = [...new Set(results.flatMap((r) => Object.keys(r.byDocType)))].sort();
  lines.push(`| Model | ${types.join(" | ")} |`);
  lines.push(`| --- | ${types.map(() => "---").join(" | ")} |`);
  for (const r of results) {
    lines.push(
      `| \`${r.candidate.label}\` | ${
        types.map((t) => (r.byDocType[t] ? frac(r.byDocType[t].total) : "–")).join(" | ")
      } |`,
    );
  }
  return lines.join("\n") + "\n";
}
