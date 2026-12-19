// Shared types + the JSON schema sent to the model (structured output).
// Used by the extract-document Edge Function and by tools/eval.
// Keep this file free of imports so it runs in both places unchanged.

export const DOC_TYPES = [
  "receipt",
  "bca_transfer",
  "qris_payment",
  "unknown",
] as const;
export type DocType = typeof DOC_TYPES[number];

export const DOC_TYPE_HINTS = ["auto", "receipt", "bca_transfer", "qris_payment"] as const;
export type DocTypeHint = typeof DOC_TYPE_HINTS[number];

export const BCA_FORMATS = ["m-BCA", "myBCA", "KlikBCA"] as const;
export type BcaFormat = typeof BCA_FORMATS[number];

export const CONFIDENCE_FIELDS = ["total", "items", "occurred_at", "reference_no"] as const;
export type ConfidenceField = typeof CONFIDENCE_FIELDS[number];

/** One receipt line. Money is integer rupiah. */
export interface DraftItem {
  name: string;
  qty: number;
  unit_price: number | null;
  amount: number;
}

export interface DraftTransfer {
  bca_format: BcaFormat | null;
  to_account: string | null;
  to_name: string | null;
  to_bank: string | null;
  note: string | null;
  transfer_service: string | null;
  status: string | null;
}

/** Normalized extraction result. All money fields are integer rupiah. */
export interface Draft {
  doc_type: DocType;
  merchant_or_party: string | null;
  /** ISO 8601 with offset, e.g. 2026-12-18T17:38:00+07:00. */
  occurred_at: string | null;
  currency: "IDR";
  items: DraftItem[];
  discount: number;
  tax: number;
  service_charge: number;
  rounding: number;
  admin_fee: number;
  total: number | null;
  reference_no: string | null;
  payment_app: string | null;
  transfer: DraftTransfer;
  field_confidence: Partial<Record<ConfidenceField, number>>;
}

const nullableString = (description: string) => ({
  type: ["string", "null"],
  description,
});
const money = (description: string) => ({
  type: "integer",
  description: `${description} Bilangan bulat rupiah tanpa pemisah ribuan.`,
});
const nullableMoney = (description: string) => ({
  type: ["integer", "null"],
  description:
    `${description} Bilangan bulat rupiah tanpa pemisah ribuan. null jika tidak terbaca.`,
});
const confidence = (description: string) => ({
  type: "number",
  description: `${description} Nilai 0 sampai 1.`,
});

/**
 * JSON Schema for Gemini structured output (Interactions API
 * `response_format.schema`). Every property is required; empty values are
 * expressed as null / 0 / [] so the grammar has fewer branches.
 */
export const EXTRACTION_SCHEMA = {
  type: "object",
  properties: {
    doc_type: {
      type: "string",
      enum: [...DOC_TYPES],
      description: "Jenis dokumen.",
    },
    merchant_or_party: nullableString(
      "Nama toko/merchant (struk, QRIS) atau nama penerima (transfer).",
    ),
    occurred_at: nullableString(
      "Tanggal dan jam transaksi, format YYYY-MM-DDTHH:MM:SS tanpa zona waktu.",
    ),
    currency: { type: "string", enum: ["IDR"] },
    items: {
      type: "array",
      description: "Baris barang/jasa pada struk. Kosong untuk transfer dan QRIS.",
      items: {
        type: "object",
        properties: {
          name: { type: "string", description: "Nama item seperti tercetak." },
          qty: { type: "number", description: "Jumlah; 1 jika tidak tercetak." },
          unit_price: nullableMoney("Harga satuan sebelum diskon."),
          amount: money("Subtotal baris (qty x harga satuan), sebelum diskon."),
        },
        required: ["name", "qty", "unit_price", "amount"],
      },
    },
    discount: money("Total diskon sebagai angka positif; 0 jika tidak ada."),
    tax: money("Pajak (PPN, PB1, Pajak Resto); 0 jika tidak ada."),
    service_charge: money("Service charge; 0 jika tidak ada."),
    rounding: money("Pembulatan; negatif jika mengurangi; 0 jika tidak ada."),
    admin_fee: money("Biaya admin transfer; 0 jika tidak ada."),
    total: nullableMoney("Total yang dibayar (Total / Grand Total / Jumlah)."),
    reference_no: nullableString(
      "Nomor referensi / nomor transaksi, disalin persis termasuk huruf dan tanda hubung.",
    ),
    payment_app: nullableString("Aplikasi pembayar untuk QRIS (mis. BCA mobile, GoPay, OVO)."),
    transfer: {
      type: "object",
      description: "Detail transfer BCA. Semua null untuk struk dan QRIS.",
      properties: {
        // Plain nullable string (not an enum with null) keeps the schema in the
        // documented subset; normalize.ts maps it onto BCA_FORMATS.
        bca_format: nullableString("Format bukti BCA: m-BCA, myBCA, atau KlikBCA."),
        to_account: nullableString("Nomor rekening tujuan."),
        to_name: nullableString("Nama penerima."),
        to_bank: nullableString("Bank tujuan."),
        note: nullableString("Berita / keterangan."),
        transfer_service: nullableString("Layanan transfer (BI-FAST, LLG, RTGS, Online, dll.)."),
        status: nullableString("Status transaksi seperti tercetak (mis. Berhasil)."),
      },
      required: [
        "bca_format",
        "to_account",
        "to_name",
        "to_bank",
        "note",
        "transfer_service",
        "status",
      ],
    },
    field_confidence: {
      type: "object",
      description: "Keyakinan pembacaan per field.",
      properties: {
        total: confidence("Keyakinan nilai total."),
        items: confidence("Keyakinan daftar item."),
        occurred_at: confidence("Keyakinan tanggal dan jam."),
        reference_no: confidence("Keyakinan nomor referensi."),
      },
      required: [...CONFIDENCE_FIELDS],
    },
  },
  required: [
    "doc_type",
    "merchant_or_party",
    "occurred_at",
    "currency",
    "items",
    "discount",
    "tax",
    "service_charge",
    "rounding",
    "admin_fee",
    "total",
    "reference_no",
    "payment_app",
    "transfer",
    "field_confidence",
  ],
} as const;

/**
 * Deep copy of `schema` with `additionalProperties: false` on every object,
 * as Groq's strict structured-output mode requires (every property must also
 * be required, which EXTRACTION_SCHEMA already does).
 */
export function toStrictSchema<T>(schema: T): T {
  if (Array.isArray(schema)) return schema.map((s) => toStrictSchema(s)) as T;
  if (!schema || typeof schema !== "object") return schema;
  const copy: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(schema)) copy[key] = toStrictSchema(value);
  if (copy.type === "object") copy.additionalProperties = false;
  return copy as T;
}

/** EXTRACTION_SCHEMA for Groq `response_format.json_schema` with `strict: true`. */
export const STRICT_EXTRACTION_SCHEMA = toStrictSchema(EXTRACTION_SCHEMA);
