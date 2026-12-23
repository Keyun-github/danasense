// Accuracy of the AI in real use: what it read (extractions.raw_json) against
// what the user saved after correcting it (extractions.final_json).
//
// Reads tools/eval/out/scans.json, a list of SavedScan. The file holds personal
// data and is git-ignored. Run with:  deno task score-scans

import type { Draft } from "../../supabase/functions/extract-document/schema.ts";
import { scoreDocument, summarize, type Summary, TARGETS } from "./metrics.ts";

/** extractions.final_json: the review screen at the moment of saving, printed prices. */
export interface FinalReceipt {
  doc_type: "receipt";
  merchant_or_party: string | null;
  /** WIB, "YYYY-MM-DDTHH:MM". */
  occurred_at: string;
  /** What the user paid. */
  total: number;
  items: { name: string; amount: number }[];
  tax: number;
  service_charge: number;
  discount: number;
  rounding: number;
  /** The difference the user accepted with "Pakai total"; 0 when there was none. */
  accepted_difference: number;
}

export interface SavedScan {
  id: string;
  raw_json: Draft;
  warnings: string[];
  final_json: FinalReceipt;
}

/**
 * `byHand`: scans saved with an accepted difference. The user confirmed what they paid, but some
 * price on the screen is still wrong, so the items are not scored.
 */
export function scoreScans(scans: SavedScan[]): { summary: Summary; byHand: string[] } {
  const isOpen = (scan: SavedScan) => scan.final_json.accepted_difference !== 0;
  const scores = scans.map((scan) => {
    const truth = { ...scan.final_json, reference_no: null, verified: true };
    const score = scoreDocument(scan.raw_json, truth, scan.warnings);
    return isOpen(scan) ? { ...score, items: null } : score;
  });
  return { summary: summarize(scores), byHand: scans.filter(isOpen).map((scan) => scan.id) };
}

const pct = (rate: number) => `${(rate * 100).toFixed(1).replace(".", ",")}%`;

function verdict(rate: number | null, target: number): string {
  const result = rate === null ? "belum ada data" : rate >= target ? "lolos" : "belum";
  return `target D7 ≥ ${Math.round(target * 100)}%: ${result}`;
}

export function formatScore({ summary, byHand }: ReturnType<typeof scoreScans>): string {
  const { total, items } = summary;
  const totalRate = total.rate === null ? "" : ` (${pct(total.rate)})`;
  const lines = [
    `Struk: ${summary.documents}`,
    `Total benar: ${total.correct}/${total.total}${totalRate}, ` +
    verdict(total.rate, TARGETS.totalAccuracy),
    `F1 barang: ${items.f1 === null ? "–" : pct(items.f1)}, ${verdict(items.f1, TARGETS.itemF1)}`,
  ];
  if (byHand.length > 0) {
    lines.push(`Barang belum dinilai, diperiksa manual (${byHand.length}): ${byHand.join(", ")}`);
  }
  return lines.join("\n");
}

if (import.meta.main) {
  const path = "tools/eval/out/scans.json";
  let text: string;
  try {
    text = await Deno.readTextFile(path);
  } catch {
    console.error(`${path} belum ada. Lihat tools/eval/README.md.`);
    Deno.exit(1);
  }
  console.log(formatScore(scoreScans(JSON.parse(text))));
}
