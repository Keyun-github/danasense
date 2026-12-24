import { assertEquals } from "@std/assert";
import { normalizeDateTime, normalizeDraft, parseRupiah, referenceKey } from "./normalize.ts";

Deno.test("parseRupiah: Indonesian formats from PLAN.md", () => {
  assertEquals(parseRupiah("25.000"), 25000);
  assertEquals(parseRupiah("25.000,00"), 25000);
  assertEquals(parseRupiah("Rp 1.250.000"), 1250000);
  assertEquals(parseRupiah("Rp1.250.000"), 1250000);
  assertEquals(parseRupiah("IDR 75.500"), 75500);
});

Deno.test("parseRupiah: numbers and plain digits", () => {
  assertEquals(parseRupiah(25000), 25000);
  assertEquals(parseRupiah("25000"), 25000);
  assertEquals(parseRupiah(0), 0);
  assertEquals(parseRupiah(24999.6), 25000);
});

Deno.test("parseRupiah: comma thousands and decimal variants", () => {
  assertEquals(parseRupiah("25,000"), 25000);
  assertEquals(parseRupiah("1,250,000.00"), 1250000);
  assertEquals(parseRupiah("12.500,50"), 12501);
  assertEquals(parseRupiah("25,5"), 26);
});

Deno.test("parseRupiah: negatives", () => {
  assertEquals(parseRupiah("-5.000"), -5000);
  assertEquals(parseRupiah("(5.000)"), -5000);
  assertEquals(parseRupiah("Rp -200"), -200);
});

Deno.test("parseRupiah: unreadable values become null", () => {
  assertEquals(parseRupiah(null), null);
  assertEquals(parseRupiah(undefined), null);
  assertEquals(parseRupiah(""), null);
  assertEquals(parseRupiah("abc"), null);
  assertEquals(parseRupiah(Number.NaN), null);
  assertEquals(parseRupiah("1.2.3,4,5"), null);
});

Deno.test("normalizeDateTime: no zone -> Asia/Jakarta (+07:00)", () => {
  assertEquals(normalizeDateTime("2026-12-18T17:38:00"), "2026-12-18T17:38:00+07:00");
  assertEquals(normalizeDateTime("2026-12-18T17:38"), "2026-12-18T17:38:00+07:00");
  assertEquals(normalizeDateTime("2026-12-18 17:38:05"), "2026-12-18T17:38:05+07:00");
  assertEquals(normalizeDateTime("2026-12-18"), "2026-12-18T00:00:00+07:00");
});

Deno.test("normalizeDateTime: explicit zone is converted to +07:00", () => {
  assertEquals(normalizeDateTime("2026-12-18T17:38:00+07:00"), "2026-12-18T17:38:00+07:00");
  assertEquals(normalizeDateTime("2026-12-18T10:38:00Z"), "2026-12-18T17:38:00+07:00");
  assertEquals(normalizeDateTime("2026-12-18T18:38:00+08:00"), "2026-12-18T17:38:00+07:00");
  assertEquals(normalizeDateTime("2026-12-31T20:00:00Z"), "2027-01-01T03:00:00+07:00");
});

Deno.test("normalizeDateTime: day-first Indonesian formats", () => {
  assertEquals(normalizeDateTime("18/12/2026 17:38"), "2026-12-18T17:38:00+07:00");
  assertEquals(normalizeDateTime("18-12-2026"), "2026-12-18T00:00:00+07:00");
  assertEquals(normalizeDateTime("1/2/2026 07:05:09"), "2026-02-01T07:05:09+07:00");
});

Deno.test("normalizeDateTime: invalid values become null", () => {
  assertEquals(normalizeDateTime(null), null);
  assertEquals(normalizeDateTime(""), null);
  assertEquals(normalizeDateTime("kemarin"), null);
  assertEquals(normalizeDateTime("2026-13-01"), null);
  assertEquals(normalizeDateTime("2026-02-30T10:00:00"), null);
  assertEquals(normalizeDateTime("2026-12-18T25:00:00"), null);
});

Deno.test("normalizeDraft: receipt with string money and negative discount", () => {
  const draft = normalizeDraft({
    doc_type: "receipt",
    merchant_or_party: "  Kopi Kenangan  ",
    occurred_at: "2026-12-18T17:38:00",
    currency: "IDR",
    items: [
      { name: " Es Kopi Susu ", qty: 2, unit_price: "18.000", amount: "36.000" },
      { name: "", qty: 1, unit_price: null, amount: 5000 },
    ],
    discount: -6000,
    tax: "3.000",
    service_charge: 0,
    rounding: null,
    admin_fee: 0,
    total: "Rp 33.000",
    reference_no: " INV-001 ",
    payment_app: null,
    transfer: null,
    field_confidence: { total: 0.97, items: 1.4, occurred_at: "x" },
  });
  assertEquals(draft.doc_type, "receipt");
  assertEquals(draft.merchant_or_party, "Kopi Kenangan");
  assertEquals(draft.occurred_at, "2026-12-18T17:38:00+07:00");
  assertEquals(draft.items, [
    { name: "Es Kopi Susu", qty: 2, unit_price: 18000, amount: 36000 },
    { name: "(tanpa nama)", qty: 1, unit_price: null, amount: 5000 },
  ]);
  assertEquals(draft.discount, 6000);
  assertEquals(draft.tax, 3000);
  assertEquals(draft.rounding, 0);
  assertEquals(draft.total, 33000);
  assertEquals(draft.reference_no, "INV-001");
  assertEquals(draft.transfer.status, null);
  assertEquals(draft.field_confidence, { total: 0.97, items: 1 });
});

Deno.test("normalizeDraft: unknown doc_type and garbage input", () => {
  const draft = normalizeDraft({ doc_type: "invoice", items: "nope" });
  assertEquals(draft.doc_type, "unknown");
  assertEquals(draft.items, []);
  assertEquals(draft.total, null);
  assertEquals(draft.currency, "IDR");

  assertEquals(normalizeDraft(null).doc_type, "unknown");
});

Deno.test("normalizeDraft: items without readable amount are dropped", () => {
  const draft = normalizeDraft({
    doc_type: "receipt",
    items: [{ name: "Teh", qty: 1, amount: null }, { name: "Roti", qty: "2", amount: "10.000" }],
  });
  assertEquals(draft.items, [{ name: "Roti", qty: 2, unit_price: null, amount: 10000 }]);
});

Deno.test("normalizeDraft: BCA transfer fields and format aliases", () => {
  const draft = normalizeDraft({
    doc_type: "bca_transfer",
    merchant_or_party: "BUDI SANTOSO",
    total: 1500000,
    admin_fee: 2500,
    reference_no: "20261218-ABC123",
    transfer: {
      bca_format: "mBCA",
      to_account: "1234567890",
      to_name: "BUDI SANTOSO",
      to_bank: "BCA",
      note: "",
      transfer_service: "BI-FAST",
      status: "Berhasil",
    },
  });
  assertEquals(draft.transfer.bca_format, "m-BCA");
  assertEquals(draft.transfer.note, null);
  assertEquals(draft.admin_fee, 2500);
  assertEquals(draft.reference_no, "20261218-ABC123");

  const klik = normalizeDraft({ doc_type: "bca_transfer", transfer: { bca_format: "klik bca" } });
  assertEquals(klik.transfer.bca_format, "KlikBCA");
  const other = normalizeDraft({ doc_type: "bca_transfer", transfer: { bca_format: "Livin" } });
  assertEquals(other.transfer.bca_format, null);
});

Deno.test("normalizeDateTime: a year no receipt can have is unreadable", () => {
  for (const year of ["0202", "1901", "1999", "2100", "9999"]) {
    assertEquals(normalizeDateTime(`${year}-06-12T12:00:00`), null, year);
  }
  assertEquals(normalizeDateTime("2000-01-01T00:00:00"), "2000-01-01T00:00:00+07:00");
  assertEquals(normalizeDateTime("2099-12-31T23:59:59"), "2099-12-31T23:59:59+07:00");
});

Deno.test("parseRupiah: more than 15 digits is unreadable", () => {
  assertEquals(parseRupiah(999_999_999_999_999), 999_999_999_999_999);
  for (const value of [1e15, -1e15, 1e24, "1000000000000000", "1.000.000.000.000.000"]) {
    assertEquals(parseRupiah(value), null, String(value));
  }
});

Deno.test("referenceKey: without spaces, null when nothing is left", () => {
  assertEquals(referenceKey(" 2612 2312 40 "), "2612231240");
  assertEquals(referenceKey("KBCA-12-1020"), "KBCA-12-1020");
  assertEquals(referenceKey("  "), null);
  assertEquals(referenceKey(null), null);
});
