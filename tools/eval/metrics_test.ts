import { assertAlmostEquals, assertEquals } from "@std/assert";
import { normalizeDraft } from "../../supabase/functions/extract-document/normalize.ts";
import {
  checkGroundTruth,
  dateMatches,
  type GroundTruth,
  matchItems,
  meetsTargets,
  merchantMatches,
  scoreDocument,
  similarity,
  summarize,
} from "./metrics.ts";

const truth: GroundTruth = {
  doc_type: "receipt",
  merchant_or_party: "Indomaret",
  occurred_at: "2026-12-18T17:38:00",
  total: 21450,
  reference_no: null,
  items: [
    { name: "Aqua 600ml", amount: 8000 },
    { name: "Roti Sari Coklat", amount: 12000 },
  ],
  verified: true,
};

Deno.test("similarity ignores case and punctuation", () => {
  assertEquals(similarity("AQUA 600ML", "aqua-600ml"), 1);
  assertAlmostEquals(similarity("kopi", "kopo"), 0.75);
});

Deno.test("merchantMatches: containment and near-spelling", () => {
  assertEquals(merchantMatches("INDOMARET SUDIRMAN", "Indomaret"), true);
  assertEquals(merchantMatches("Indomarat", "Indomaret"), true);
  assertEquals(merchantMatches("Alfamart", "Indomaret"), false);
  assertEquals(merchantMatches(null, "Indomaret"), false);
});

Deno.test("dateMatches: same minute, or same day for date-only truth", () => {
  assertEquals(dateMatches("2026-12-18T17:38:59+07:00", "2026-12-18T17:38:00"), true);
  assertEquals(dateMatches("2026-12-18T17:39:00+07:00", "2026-12-18T17:38"), false);
  assertEquals(dateMatches("2026-12-18T23:10:00+07:00", "2026-12-18"), true);
  assertEquals(dateMatches(null, "2026-12-18"), false);
});

Deno.test("matchItems: needs same amount and similar name, one-to-one", () => {
  assertEquals(
    matchItems(
      [
        { name: "AQUA 600 ML", amount: 8000 },
        { name: "Roti Sari Cokelat", amount: 12000 },
        { name: "Tas Belanja", amount: 500 },
      ],
      truth.items,
    ),
    { tp: 2, fp: 1, fn: 0 },
  );
  assertEquals(matchItems([{ name: "Aqua 600ml", amount: 8500 }], truth.items), {
    tp: 0,
    fp: 1,
    fn: 2,
  });
  assertEquals(
    matchItems(
      [{ name: "Aqua 600ml", amount: 8000 }, { name: "Aqua 600ml", amount: 8000 }],
      [{ name: "Aqua 600ml", amount: 8000 }],
    ),
    { tp: 1, fp: 1, fn: 0 },
  );
});

Deno.test("scoreDocument: correct receipt", () => {
  const draft = normalizeDraft({
    doc_type: "receipt",
    merchant_or_party: "INDOMARET",
    occurred_at: "2026-12-18T17:38:00",
    total: 21450,
    items: [{ name: "AQUA 600ML", qty: 1, amount: 8000 }, {
      name: "ROTI SARI COKLAT",
      qty: 1,
      amount: 12000,
    }],
  });
  assertEquals(scoreDocument(draft, truth, []), {
    doc_type: true,
    total: true,
    occurred_at: true,
    merchant: true,
    reference_no: null,
    admin_fee: null,
    items: { tp: 2, fp: 0, fn: 0 },
    total_validation_passed: true,
  });
});

Deno.test("scoreDocument: the admin fee of a transfer", () => {
  const transfer: GroundTruth = { ...truth, doc_type: "bca_transfer", items: [], admin_fee: 2500 };
  const read = (admin_fee: number) => normalizeDraft({ doc_type: "bca_transfer", admin_fee });
  assertEquals(scoreDocument(read(2500), transfer, []).admin_fee, true);
  assertEquals(scoreDocument(read(0), transfer, []).admin_fee, false);
  assertEquals(scoreDocument(null, transfer, []).admin_fee, false);
  // Not in the file: not scored, also when the model read a fee.
  const { admin_fee: _, ...unknown } = transfer;
  assertEquals(scoreDocument(read(2500), unknown, []).admin_fee, null);
  assertEquals(scoreDocument(null, unknown, []).admin_fee, null);

  const scores = [read(2500), read(0)].map((draft) => scoreDocument(draft, transfer, []));
  assertEquals(summarize(scores).admin_fee, { correct: 1, total: 2, rate: 0.5 });
});

Deno.test("checkGroundTruth: admin_fee may be left out, but not be something else", () => {
  const problem = ["admin_fee must be a whole number, 0 or more"];
  assertEquals(checkGroundTruth({ ...truth, admin_fee: 0 }), []);
  for (const admin_fee of ["2500", -1, 2500.5, null]) {
    assertEquals(checkGroundTruth({ ...truth, admin_fee }), problem);
  }
});

Deno.test("scoreDocument: failed call counts as wrong", () => {
  const score = scoreDocument(null, truth, []);
  assertEquals(score.total, false);
  assertEquals(score.items, { tp: 0, fp: 0, fn: 2 });
  assertEquals(score.total_validation_passed, false);
});

Deno.test("summarize + meetsTargets", () => {
  const good = scoreDocument(
    normalizeDraft({
      doc_type: "receipt",
      merchant_or_party: "Indomaret",
      occurred_at: "2026-12-18T17:38",
      total: 21450,
      items: truth.items,
    }),
    truth,
    [],
  );
  const bad = scoreDocument(null, truth, []);
  const transfer = scoreDocument(
    normalizeDraft({ doc_type: "bca_transfer", total: 1000, reference_no: "R1" }),
    { ...truth, doc_type: "bca_transfer", items: [], reference_no: "R1", total: 1000 },
    ["TRANSFER_NOT_SUCCESS"],
  );

  const s = summarize([good, bad, transfer], 1);
  assertEquals(s.documents, 3);
  assertEquals(s.errors, 1);
  assertEquals(s.total, { correct: 2, total: 3, rate: 2 / 3 });
  assertEquals(s.reference_no, { correct: 1, total: 1, rate: 1 });
  assertEquals(s.items.tp, 2);
  assertEquals(s.items.fn, 2);
  assertAlmostEquals(s.items.f1!, 2 / 3);
  assertEquals(s.total_validation, { correct: 1, total: 2, rate: 0.5 });
  assertEquals(meetsTargets(s), false);
  assertEquals(meetsTargets(summarize([good, transfer])), true);
  assertEquals(summarize([transfer]).items.f1, null);
});

Deno.test("checkGroundTruth flags malformed files", () => {
  assertEquals(checkGroundTruth(truth), []);
  assertEquals(
    checkGroundTruth({
      doc_type: "invoice",
      merchant_or_party: 1,
      occurred_at: "2026-13-01",
      total: 10.5,
      reference_no: null,
      items: [{ name: "x", amount: "1000" }],
    }),
    [
      "doc_type must be receipt | bca_transfer | qris_payment",
      "merchant_or_party must be string or null",
      "occurred_at is not a valid date",
      "total must be integer or null",
      "items[0].amount must be integer",
      "verified must be true or false",
    ],
  );
});
