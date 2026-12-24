// Scoring of extraction drafts against ground truth. Pure functions.

import type { DocType, Draft } from "../../supabase/functions/extract-document/schema.ts";
import { normalizeDateTime } from "../../supabase/functions/extract-document/normalize.ts";

/** D7 (CLAUDE.md): targets that must be met before Fase 4. */
export const TARGETS = { totalAccuracy: 0.98, itemF1: 0.9 } as const;

/** Minimum name similarity for a predicted item to match a ground-truth item. */
export const ITEM_NAME_SIMILARITY = 0.8;
export const MERCHANT_SIMILARITY = 0.8;

export interface GroundTruthItem {
  name: string;
  amount: number;
}

/** One file tools/eval/dataset/<id>.json next to the image <id>.<ext>. */
export interface GroundTruth {
  doc_type: Exclude<DocType, "unknown">;
  merchant_or_party: string | null;
  /** "YYYY-MM-DDTHH:MM[:SS]" (Asia/Jakarta) or "YYYY-MM-DD" when no time is printed. */
  occurred_at: string | null;
  total: number | null;
  reference_no: string | null;
  /** Transfers only; left out when unknown. */
  admin_fee?: number;
  /** Receipts only; [] for transfers and QRIS. */
  items: GroundTruthItem[];
  /** true once the user has checked the values against the image. */
  verified: boolean;
  notes?: string;
}

export interface DocScore {
  doc_type: boolean;
  /** null when the ground truth has no value for the field. */
  total: boolean | null;
  occurred_at: boolean | null;
  merchant: boolean | null;
  reference_no: boolean | null;
  admin_fee: boolean | null;
  items: { tp: number; fp: number; fn: number } | null;
  /** Receipts only: the draft passed the TOTAL_MISMATCH check. */
  total_validation_passed: boolean | null;
}

export function normalizeName(s: string): string {
  return s.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
}

export function levenshtein(a: string, b: string): number {
  if (a === b) return 0;
  let prev = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 1; i <= a.length; i++) {
    const cur = [i];
    for (let j = 1; j <= b.length; j++) {
      cur[j] = Math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
    }
    prev = cur;
  }
  return prev[b.length];
}

/** 1 − edit distance / longer length, on normalized names. */
export function similarity(a: string, b: string): number {
  const x = normalizeName(a);
  const y = normalizeName(b);
  if (x === "" && y === "") return 1;
  return 1 - levenshtein(x, y) / Math.max(x.length, y.length);
}

export function merchantMatches(predicted: string | null, truth: string): boolean {
  if (predicted === null) return false;
  const p = normalizeName(predicted);
  const t = normalizeName(truth);
  if (p === "" || t === "") return false;
  // Branch suffixes ("Indomaret Sudirman") count when the brand is there.
  if (p.includes(t) || t.includes(p)) return true;
  return similarity(p, t) >= MERCHANT_SIMILARITY;
}

/** Same minute (or same day when the ground truth has no time). */
export function dateMatches(predicted: string | null, truth: string): boolean {
  if (predicted === null) return false;
  const dateOnly = /^\d{4}-\d{2}-\d{2}$/.test(truth.trim());
  const p = normalizeDateTime(predicted);
  const t = normalizeDateTime(truth);
  if (p === null || t === null) return false;
  return dateOnly ? p.slice(0, 10) === t.slice(0, 10) : p.slice(0, 16) === t.slice(0, 16);
}

/**
 * Greedy one-to-one matching: same amount and name similarity ≥ threshold,
 * best similarity first.
 */
export function matchItems(
  predicted: { name: string; amount: number }[],
  truth: GroundTruthItem[],
): { tp: number; fp: number; fn: number } {
  const pairs: { p: number; t: number; sim: number }[] = [];
  predicted.forEach((pi, p) =>
    truth.forEach((ti, t) => {
      if (pi.amount !== ti.amount) return;
      const sim = similarity(pi.name, ti.name);
      if (sim >= ITEM_NAME_SIMILARITY) pairs.push({ p, t, sim });
    })
  );
  pairs.sort((a, b) => b.sim - a.sim);
  const usedP = new Set<number>();
  const usedT = new Set<number>();
  for (const { p, t } of pairs) {
    if (usedP.has(p) || usedT.has(t)) continue;
    usedP.add(p);
    usedT.add(t);
  }
  const tp = usedP.size;
  return { tp, fp: predicted.length - tp, fn: truth.length - tp };
}

/** Scores one document. `draft` is null when the API call failed. */
export function scoreDocument(
  draft: Draft | null,
  truth: GroundTruth,
  warnings: string[],
): DocScore {
  const isReceipt = truth.doc_type === "receipt";
  if (draft === null) {
    return {
      doc_type: false,
      total: truth.total === null ? null : false,
      occurred_at: truth.occurred_at === null ? null : false,
      merchant: truth.merchant_or_party === null ? null : false,
      reference_no: truth.reference_no === null ? null : false,
      admin_fee: truth.admin_fee === undefined ? null : false,
      items: isReceipt ? { tp: 0, fp: 0, fn: truth.items.length } : null,
      total_validation_passed: isReceipt ? false : null,
    };
  }
  return {
    doc_type: draft.doc_type === truth.doc_type,
    total: truth.total === null ? null : draft.total === truth.total,
    occurred_at: truth.occurred_at === null
      ? null
      : dateMatches(draft.occurred_at, truth.occurred_at),
    merchant: truth.merchant_or_party === null
      ? null
      : merchantMatches(draft.merchant_or_party, truth.merchant_or_party),
    reference_no: truth.reference_no === null
      ? null
      : draft.reference_no?.trim() === truth.reference_no.trim(),
    admin_fee: truth.admin_fee === undefined ? null : draft.admin_fee === truth.admin_fee,
    items: isReceipt ? matchItems(draft.items, truth.items) : null,
    total_validation_passed: isReceipt ? !warnings.includes("TOTAL_MISMATCH") : null,
  };
}

export interface FieldRate {
  correct: number;
  total: number;
  /** null when no document has the field. */
  rate: number | null;
}

export interface Summary {
  documents: number;
  errors: number;
  doc_type: FieldRate;
  total: FieldRate;
  occurred_at: FieldRate;
  merchant: FieldRate;
  reference_no: FieldRate;
  admin_fee: FieldRate;
  items: {
    tp: number;
    fp: number;
    fn: number;
    precision: number | null;
    recall: number | null;
    f1: number | null;
  };
  total_validation: FieldRate;
}

function rate(values: (boolean | null)[]): FieldRate {
  const counted = values.filter((v): v is boolean => v !== null);
  const correct = counted.filter(Boolean).length;
  return { correct, total: counted.length, rate: counted.length ? correct / counted.length : null };
}

export function summarize(scores: DocScore[], errors = 0): Summary {
  const tp = scores.reduce((s, x) => s + (x.items?.tp ?? 0), 0);
  const fp = scores.reduce((s, x) => s + (x.items?.fp ?? 0), 0);
  const fn = scores.reduce((s, x) => s + (x.items?.fn ?? 0), 0);
  const precision = tp + fp ? tp / (tp + fp) : null;
  const recall = tp + fn ? tp / (tp + fn) : null;
  const f1 = precision !== null && recall !== null && precision + recall > 0
    ? (2 * precision * recall) / (precision + recall)
    : precision === null && recall === null
    ? null
    : 0;
  return {
    documents: scores.length,
    errors,
    doc_type: rate(scores.map((s) => s.doc_type)),
    total: rate(scores.map((s) => s.total)),
    occurred_at: rate(scores.map((s) => s.occurred_at)),
    merchant: rate(scores.map((s) => s.merchant)),
    reference_no: rate(scores.map((s) => s.reference_no)),
    admin_fee: rate(scores.map((s) => s.admin_fee)),
    items: { tp, fp, fn, precision, recall, f1 },
    total_validation: rate(scores.map((s) => s.total_validation_passed)),
  };
}

/** D7 verdict. Items only count when the run contained receipts. */
export function meetsTargets(summary: Summary): boolean {
  const totalOk = summary.total.rate !== null && summary.total.rate >= TARGETS.totalAccuracy;
  const itemsOk = summary.items.f1 === null || summary.items.f1 >= TARGETS.itemF1;
  return totalOk && itemsOk;
}

/** Checks a parsed ground-truth file; returns a list of problems. */
export function checkGroundTruth(value: unknown): string[] {
  const problems: string[] = [];
  const v = value as Record<string, unknown>;
  if (v === null || typeof v !== "object") return ["not an object"];
  if (!["receipt", "bca_transfer", "qris_payment"].includes(v.doc_type as string)) {
    problems.push("doc_type must be receipt | bca_transfer | qris_payment");
  }
  for (const key of ["merchant_or_party", "occurred_at", "reference_no"]) {
    if (v[key] !== null && typeof v[key] !== "string") {
      problems.push(`${key} must be string or null`);
    }
  }
  if (typeof v.occurred_at === "string" && normalizeDateTime(v.occurred_at) === null) {
    problems.push("occurred_at is not a valid date");
  }
  if (v.total !== null && !Number.isInteger(v.total)) {
    problems.push("total must be integer or null");
  }
  if (
    v.admin_fee !== undefined && !(Number.isInteger(v.admin_fee) && (v.admin_fee as number) >= 0)
  ) {
    problems.push("admin_fee must be a whole number, 0 or more");
  }
  if (!Array.isArray(v.items)) {
    problems.push("items must be an array");
  } else {
    v.items.forEach((item: Record<string, unknown>, i: number) => {
      if (typeof item?.name !== "string") problems.push(`items[${i}].name must be string`);
      if (!Number.isInteger(item?.amount)) problems.push(`items[${i}].amount must be integer`);
    });
  }
  if (typeof v.verified !== "boolean") problems.push("verified must be true or false");
  return problems;
}
