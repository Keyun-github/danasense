// What the Edge Function reads and writes. The client carries the user's own
// token, so Row Level Security decides what is visible; no secret key is used.

import type { SupabaseClient } from "npm:@supabase/supabase-js@2.121.0";
import type { DocType, Draft } from "./schema.ts";
import { DUPLICATE_WINDOW_MS, type RecentTransaction, type WarningCode } from "./validate.ts";

export interface NewExtraction {
  doc_type: DocType;
  model: string;
  /** The normalized draft, exactly as sent to the app. */
  raw_json: Draft;
  warnings: WarningCode[];
}

/** Everything the function reads or writes, always as the signed-in user (RLS). */
export interface ScanStore {
  hasActiveWallet(): Promise<boolean>;
  hasActiveExpenseCategory(): Promise<boolean>;
  countReadsSince(since: Date): Promise<number>;
  /** Expenses and transfers of exactly `total`, at most DUPLICATE_WINDOW_MS from `at`. */
  paymentsNear(at: Date, total: number): Promise<RecentTransaction[]>;
  /** Amounts of the transactions with this `referenceKey`. */
  totalsWithReference(key: string): Promise<number[]>;
  /** Returns the new row's id. */
  saveExtraction(row: NewExtraction): Promise<string>;
}

/** Carries only a code, never a database message: that can hold the user's data. */
export class StoreError extends Error {
  constructor(readonly code: string) {
    super(`Database error ${code}`);
    this.name = "StoreError";
  }
}

interface Answer {
  error: { code?: string } | null;
  status: number;
}

/** A HEAD answer has no body, so then the HTTP status is the only code there is. */
function check(answer: Answer): void {
  if (answer.error) throw new StoreError(answer.error.code || String(answer.status));
}

export function supabaseStore(client: SupabaseClient): ScanStore {
  /** The gates of the scan button; the database decides them for the app and for us. */
  const ask = async (fn: string) => {
    const answer = await client.rpc(fn);
    check(answer);
    return answer.data === true;
  };

  return {
    hasActiveWallet: () => ask("has_active_wallet"),
    hasActiveExpenseCategory: () => ask("has_active_expense_category"),

    async countReadsSince(since) {
      const answer = await client.from("extractions")
        .select("id", { count: "exact", head: true }).gte("created_at", since.toISOString());
      check(answer);
      // Never "no reads yet": that would switch the daily limit off.
      if (answer.count === null) throw new StoreError("no_count");
      return answer.count;
    },

    async paymentsNear(at, total) {
      const iso = (offset: number) => new Date(at.getTime() + offset).toISOString();
      const answer = await client.from("transactions")
        .select("total_amount, occurred_at")
        .in("type", ["expense", "transfer"]).eq("total_amount", total)
        .gte("occurred_at", iso(-DUPLICATE_WINDOW_MS)).lte("occurred_at", iso(DUPLICATE_WINDOW_MS))
        // The user is already waiting for the AI, and this is only for a warning.
        .retry(false);
      check(answer);
      return (answer.data ?? []).map((row) => ({
        total: row.total_amount,
        occurred_at: row.occurred_at,
      }));
    },

    async totalsWithReference(key) {
      const answer = await client.from("transactions")
        .select("total_amount").eq("reference_no", key).retry(false);
      check(answer);
      return (answer.data ?? []).map((row) => row.total_amount);
    },

    async saveExtraction(row) {
      const answer = await client.from("extractions").insert(row).select("id").single();
      check(answer);
      return answer.data!.id;
    },
  };
}
