import { assertEquals } from "@std/assert";
import { normalizeDraft } from "./normalize.ts";
import type { Draft } from "./schema.ts";
import { receiptComputedTotal, validateDraft, type ValidationContext } from "./validate.ts";

const NOW = new Date("2026-12-19T12:00:00+07:00");
const ctx: ValidationContext = { now: NOW };

function receipt(overrides: Record<string, unknown> = {}): Draft {
  return normalizeDraft({
    doc_type: "receipt",
    merchant_or_party: "Indomaret",
    occurred_at: "2026-12-18T17:38:00",
    items: [
      { name: "Aqua 600ml", qty: 2, unit_price: 4000, amount: 8000 },
      { name: "Roti Sari", qty: 1, unit_price: 12000, amount: 12000 },
    ],
    discount: 1000,
    tax: 2000,
    service_charge: 500,
    rounding: -50,
    total: 21450,
    reference_no: "TRX-1",
    field_confidence: { total: 0.99, items: 0.95, occurred_at: 0.9, reference_no: 0.9 },
    ...overrides,
  });
}

function transfer(overrides: Record<string, unknown> = {}): Draft {
  return normalizeDraft({
    doc_type: "bca_transfer",
    merchant_or_party: "BUDI",
    occurred_at: "2026-12-18T09:00:00",
    total: 150000,
    admin_fee: 2500,
    reference_no: "REF-123",
    transfer: { bca_format: "m-BCA", status: "m-Transfer: BERHASIL" },
    field_confidence: { total: 0.99, items: 0, occurred_at: 0.95, reference_no: 0.95 },
    ...overrides,
  });
}

Deno.test("a consistent receipt has no warnings", () => {
  const draft = receipt();
  assertEquals(receiptComputedTotal(draft), 21450);
  assertEquals(validateDraft(draft, ctx), []);
});

Deno.test("TOTAL_MISMATCH: tolerance is Rp100", () => {
  assertEquals(validateDraft(receipt({ total: 21550 }), ctx), []);
  assertEquals(validateDraft(receipt({ total: 21350 }), ctx), []);
  assertEquals(validateDraft(receipt({ total: 21551 }), ctx), ["TOTAL_MISMATCH"]);
  assertEquals(validateDraft(receipt({ total: 21349 }), ctx), ["TOTAL_MISMATCH"]);
});

Deno.test("TOTAL_MISMATCH: unreadable total or no items on a receipt", () => {
  assertEquals(validateDraft(receipt({ total: null }), ctx), ["TOTAL_MISMATCH"]);
  assertEquals(
    validateDraft(receipt({ items: [], discount: 0, tax: 0, service_charge: 0, rounding: 0 }), ctx),
    ["TOTAL_MISMATCH"],
  );
});

Deno.test("ITEM_MISMATCH: qty x unit_price must equal amount (tolerance Rp1)", () => {
  const draft = receipt({
    items: [
      { name: "A", qty: 2, unit_price: 4000, amount: 8001 },
      { name: "B", qty: 3, unit_price: 1000, amount: 3500 },
      { name: "C", qty: 1, unit_price: null, amount: 9000 },
    ],
    discount: 0,
    tax: 0,
    service_charge: 0,
    rounding: 0,
    total: 20501,
  });
  assertEquals(validateDraft(draft, ctx), ["ITEM_MISMATCH:1"]);
});

Deno.test("ITEM_MISMATCH: a unit price rounded to whole rupiah is not a mismatch", () => {
  const warningsFor = (unit_price: number) =>
    validateDraft(
      receipt({
        items: [{ name: "A", qty: 7, unit_price, amount: 10000 }],
        discount: 0,
        tax: 0,
        service_charge: 0,
        rounding: 0,
        total: 10000,
      }),
      ctx,
    );
  // 10000 / 7 = 1428.57: rounded up gives 10003, cut off gives 9996.
  assertEquals(warningsFor(1429), []);
  assertEquals(warningsFor(1428), []);
  // Rp2 off per unit is more than rounding can explain.
  assertEquals(warningsFor(1430), ["ITEM_MISMATCH:0"]);
  assertEquals(warningsFor(1427), ["ITEM_MISMATCH:0"]);
});

Deno.test("DATE_SUSPICIOUS: future or older than one year", () => {
  assertEquals(validateDraft(receipt({ occurred_at: "2026-12-19T12:04:00" }), ctx), []);
  assertEquals(validateDraft(receipt({ occurred_at: "2026-12-20T08:00:00" }), ctx), [
    "DATE_SUSPICIOUS",
  ]);
  assertEquals(validateDraft(receipt({ occurred_at: "2025-12-20T08:00:00" }), ctx), []);
  assertEquals(validateDraft(receipt({ occurred_at: "2025-12-18T08:00:00" }), ctx), [
    "DATE_SUSPICIOUS",
  ]);
});

Deno.test("the same number and amount is already recorded", () => {
  // Also paid within 5 minutes: one warning is enough.
  const recentTransactions = [{ total: 150000, occurred_at: "2026-12-18T09:00:00+07:00" }];
  assertEquals(
    validateDraft(transfer(), {
      now: NOW,
      sameReferenceTotals: [99000, 150000],
      recentTransactions,
    }),
    ["ALREADY_RECORDED"],
  );
});

Deno.test("the same number with another amount is only a warning", () => {
  const warningsFor = (sameReferenceTotals: number[], overrides = {}) =>
    validateDraft(transfer(overrides), { now: NOW, sameReferenceTotals });
  assertEquals(warningsFor([99000]), ["POSSIBLE_DUPLICATE"]);
  assertEquals(warningsFor([]), []);
  // The amount could not be read, so it cannot be compared.
  assertEquals(warningsFor([150000], { total: null }), ["POSSIBLE_DUPLICATE"]);
});

Deno.test("POSSIBLE_DUPLICATE: same total within 5 minutes, whatever the name", () => {
  const paidAt = (occurred_at: string, total = 21450) => ({
    now: NOW,
    recentTransactions: [{ total, occurred_at }],
  });
  assertEquals(validateDraft(receipt(), paidAt("2026-12-18T17:42:00+07:00")), [
    "POSSIBLE_DUPLICATE",
  ]);
  assertEquals(validateDraft(receipt(), paidAt("2026-12-18T17:44:00+07:00")), []);
  assertEquals(validateDraft(receipt(), paidAt("2026-12-18T17:38:00+07:00", 21451)), []);
});

Deno.test("TRANSFER_NOT_SUCCESS: status must mention Berhasil/Sukses/Success", () => {
  assertEquals(validateDraft(transfer(), ctx), []);
  assertEquals(validateDraft(transfer({ transfer: { status: "Transaksi Sukses" } }), ctx), []);
  assertEquals(validateDraft(transfer({ transfer: { status: "Success" } }), ctx), []);
  assertEquals(validateDraft(transfer({ transfer: { status: "Gagal" } }), ctx), [
    "TRANSFER_NOT_SUCCESS",
  ]);
  assertEquals(validateDraft(transfer({ transfer: { status: null } }), ctx), [
    "TRANSFER_NOT_SUCCESS",
  ]);
});

Deno.test("LOW_CONFIDENCE: per relevant field below 0.8", () => {
  const draft = receipt({
    field_confidence: { total: 0.79, items: 0.8, occurred_at: 0.5, reference_no: 0.1 },
  });
  assertEquals(validateDraft(draft, ctx), [
    "LOW_CONFIDENCE:total",
    "LOW_CONFIDENCE:occurred_at",
    "LOW_CONFIDENCE:reference_no",
  ]);
  // items confidence does not apply to transfers; reference_no only when present on receipts
  assertEquals(validateDraft(transfer(), ctx), []);
  assertEquals(
    validateDraft(receipt({ reference_no: null, field_confidence: { reference_no: 0 } }), ctx),
    [],
  );
});

Deno.test("UNSUPPORTED_DOCUMENT stops other checks", () => {
  const draft = normalizeDraft({ doc_type: "unknown", field_confidence: { total: 0 } });
  assertEquals(validateDraft(draft, ctx), ["UNSUPPORTED_DOCUMENT"]);
});

Deno.test("QRIS is not checked against items", () => {
  const draft = normalizeDraft({
    doc_type: "qris_payment",
    merchant_or_party: "Warung Bu Sri",
    occurred_at: "2026-12-18T12:00:00",
    total: 25000,
    reference_no: "QR-1",
  });
  assertEquals(validateDraft(draft, ctx), []);
});
