// Automatic checks on a normalized Draft (PLAN.md Bagian 8, "Validasi
// otomatis"). Pure: everything from the database comes in through the context.

import type { ConfidenceField, Draft } from "./schema.ts";

export const TOTAL_TOLERANCE = 100;
/**
 * Per unit: unit_price is whole rupiah, so rounding it (e.g. 10000 / 7) is off by less than
 * Rp1 for every unit of qty.
 */
export const ITEM_TOLERANCE = 1;
export const LOW_CONFIDENCE_THRESHOLD = 0.8;
export const DUPLICATE_WINDOW_MS = 5 * 60_000;
/** Allowance for clock skew before a date counts as "in the future". */
export const FUTURE_TOLERANCE_MS = 5 * 60_000;
export const MAX_AGE_MS = 365 * 24 * 60 * 60_000;

/** Warning codes. ITEM_MISMATCH and LOW_CONFIDENCE carry a suffix. */
export type WarningCode =
  | "UNSUPPORTED_DOCUMENT"
  | "TOTAL_MISMATCH"
  | `ITEM_MISMATCH:${number}`
  | "DATE_SUSPICIOUS"
  | "POSSIBLE_DUPLICATE"
  | "TRANSFER_NOT_SUCCESS"
  | `LOW_CONFIDENCE:${ConfidenceField}`;

export interface RecentTransaction {
  merchant: string | null;
  total: number;
  /** ISO 8601 with offset. */
  occurred_at: string;
}

export interface ValidationContext {
  now: Date;
  /** reference_no values the user already saved. */
  existingReferenceNos?: Iterable<string>;
  /** The user's transactions around the draft's time (for merchant + total duplicates). */
  recentTransactions?: RecentTransaction[];
}

/** Σ item − discount + tax + service + rounding. */
export function receiptComputedTotal(draft: Draft): number {
  const items = draft.items.reduce((sum, item) => sum + item.amount, 0);
  return items - draft.discount + draft.tax + draft.service_charge + draft.rounding;
}

export function validateDraft(draft: Draft, ctx: ValidationContext): WarningCode[] {
  if (draft.doc_type === "unknown") return ["UNSUPPORTED_DOCUMENT"];

  const warnings: WarningCode[] = [];

  if (draft.doc_type === "receipt") {
    if (
      draft.total === null ||
      Math.abs(receiptComputedTotal(draft) - draft.total) > TOTAL_TOLERANCE
    ) {
      warnings.push("TOTAL_MISMATCH");
    }
    draft.items.forEach((item, index) => {
      if (
        item.unit_price !== null &&
        Math.abs(item.qty * item.unit_price - item.amount) > ITEM_TOLERANCE * Math.max(1, item.qty)
      ) {
        warnings.push(`ITEM_MISMATCH:${index}`);
      }
    });
  }

  const occurredMs = draft.occurred_at ? Date.parse(draft.occurred_at) : Number.NaN;
  if (Number.isFinite(occurredMs)) {
    const nowMs = ctx.now.getTime();
    if (occurredMs > nowMs + FUTURE_TOLERANCE_MS || occurredMs < nowMs - MAX_AGE_MS) {
      warnings.push("DATE_SUSPICIOUS");
    }
  }

  if (isPossibleDuplicate(draft, occurredMs, ctx)) warnings.push("POSSIBLE_DUPLICATE");

  if (draft.doc_type === "bca_transfer" && !isSuccessStatus(draft.transfer.status)) {
    warnings.push("TRANSFER_NOT_SUCCESS");
  }

  for (const field of ["total", "items", "occurred_at", "reference_no"] as const) {
    const value = draft.field_confidence[field];
    if (
      value !== undefined && value < LOW_CONFIDENCE_THRESHOLD && confidenceApplies(draft, field)
    ) {
      warnings.push(`LOW_CONFIDENCE:${field}`);
    }
  }

  return warnings;
}

function isSuccessStatus(status: string | null): boolean {
  return status !== null && /berhasil|sukses|success/i.test(status);
}

function confidenceApplies(draft: Draft, field: ConfidenceField): boolean {
  switch (field) {
    case "items":
      return draft.doc_type === "receipt";
    case "reference_no":
      return draft.doc_type !== "receipt" || draft.reference_no !== null;
    default:
      return true;
  }
}

function sameMerchant(a: string | null, b: string | null): boolean {
  if (a === null || b === null) return false;
  const key = (s: string) => s.trim().toLowerCase().replace(/\s+/g, " ");
  return key(a) === key(b);
}

function isPossibleDuplicate(draft: Draft, occurredMs: number, ctx: ValidationContext): boolean {
  if (draft.reference_no !== null && ctx.existingReferenceNos) {
    for (const ref of ctx.existingReferenceNos) {
      if (ref.trim() === draft.reference_no) return true;
    }
  }
  if (draft.total === null || !Number.isFinite(occurredMs)) return false;
  return (ctx.recentTransactions ?? []).some((tx) =>
    tx.total === draft.total &&
    sameMerchant(tx.merchant, draft.merchant_or_party) &&
    Math.abs(Date.parse(tx.occurred_at) - occurredMs) <= DUPLICATE_WINDOW_MS
  );
}
