import { assertEquals } from "@std/assert";
import { normalizeDraft } from "../../supabase/functions/extract-document/normalize.ts";
import { type FinalReceipt, formatScore, type SavedScan, scoreScans } from "./score_scans.ts";

const FINAL: FinalReceipt = {
  doc_type: "receipt",
  merchant_or_party: "Warung Sari",
  occurred_at: "2026-12-23T12:38",
  total: 92900,
  items: [{ name: "Nasi ayam", amount: 50000 }, { name: "Shampo", amount: 32900 }],
  tax: 10000,
  service_charge: 0,
  discount: 0,
  rounding: 0,
  accepted_difference: 0,
};

/** A scan where the AI read everything right, except for `read`. */
function scan(id: string, read: Record<string, unknown> = {}, final: Partial<FinalReceipt> = {}) {
  const raw = { ...FINAL, occurred_at: "2026-12-23T12:38:00", ...read };
  return {
    id,
    raw_json: normalizeDraft(raw),
    warnings: [],
    final_json: { ...FINAL, ...final },
  } as SavedScan;
}

const WRONG_ITEM = {
  items: [{ name: "Nasi ayam", amount: 50000 }, { name: "Shampo", amount: 32000 }],
};

Deno.test("a correct scan scores full marks", () => {
  const { summary, byHand } = scoreScans([scan("a")]);
  assertEquals([summary.total.correct, summary.total.total], [1, 1]);
  assertEquals([summary.items.f1, summary.merchant.rate, summary.occurred_at.rate], [1, 1, 1]);
  assertEquals(byHand, []);
});

Deno.test("a price the user corrected counts against the AI", () => {
  const { summary } = scoreScans([scan("a", WRONG_ITEM)]);
  assertEquals(
    [summary.items.tp, summary.items.fp, summary.items.fn, summary.total.rate],
    [1, 1, 1, 1],
  );
});

Deno.test("an accepted difference: the total counts, the items are checked by hand", () => {
  const { summary, byHand } = scoreScans([
    scan("a"),
    scan("b", WRONG_ITEM, { ...WRONG_ITEM, accepted_difference: 900 }),
    scan("c", { total: 92000 }, { accepted_difference: 900 }),
  ]);
  assertEquals(byHand, ["b", "c"]);
  assertEquals([summary.items.tp, summary.items.fp, summary.items.fn], [2, 0, 0]);
  assertEquals([summary.total.correct, summary.total.total], [2, 3]);
});

Deno.test("no scans: nothing to judge", () => {
  const result = scoreScans([]);
  assertEquals([result.summary.total.rate, result.summary.items.f1], [null, null]);
  assertEquals(formatScore(result).includes("belum ada data"), true);
});

Deno.test("formatScore compares with D7", () => {
  const good = formatScore(scoreScans(Array.from({ length: 10 }, (_, i) => scan(`s${i}`))));
  assertEquals(good.includes("Total benar: 10/10 (100,0%), target D7 ≥ 98%: lolos"), true, good);
  assertEquals(good.includes("F1 barang: 100,0%, target D7 ≥ 90%: lolos"), true, good);

  const bad = formatScore(scoreScans([
    scan("a", { ...WRONG_ITEM, total: 1 }),
    scan("b", {}, { accepted_difference: 900 }),
  ]));
  assertEquals(bad.includes("Total benar: 1/2 (50,0%), target D7 ≥ 98%: belum"), true, bad);
  assertEquals(bad.includes("F1 barang: 50,0%, target D7 ≥ 90%: belum"), true, bad);
  assertEquals(bad.includes("diperiksa manual (1): b"), true, bad);
});
