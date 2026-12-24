// Turns Gemini's raw JSON into a well-typed Draft: integer rupiah, ISO dates
// in Asia/Jakarta, trimmed strings. Never throws on bad input; unreadable
// values become null (or 0 for optional cost components).

import {
  type BcaFormat,
  CONFIDENCE_FIELDS,
  type ConfidenceField,
  DOC_TYPES,
  type DocType,
  type Draft,
  type DraftItem,
} from "./schema.ts";

/** Minutes east of UTC for Asia/Jakarta (WIB, no DST). */
const JAKARTA_OFFSET_MIN = 7 * 60;
/** Outside these years a date was misread. The app's date picker starts at 2000 too. */
const MIN_YEAR = 2000;
const MAX_YEAR = 2099;
/** 15 digits: exact as a number, and fits the database's bigint. */
const MAX_AMOUNT = 999_999_999_999_999;

/**
 * Parses an Indonesian money value to integer rupiah.
 * "25.000" -> 25000, "25.000,00" -> 25000, "Rp 1.250.000" -> 1250000.
 * Returns null when the value cannot be read or has more than 15 digits.
 */
export function parseRupiah(value: unknown): number | null {
  const amount = readRupiah(value);
  return amount === null || Math.abs(amount) > MAX_AMOUNT ? null : amount;
}

function readRupiah(value: unknown): number | null {
  if (typeof value === "number") {
    return Number.isFinite(value) ? Math.round(value) : null;
  }
  if (typeof value !== "string") return null;

  let s = value.trim();
  let negative = false;
  if (/^\(.*\)$/.test(s)) {
    negative = true;
    s = s.slice(1, -1);
  }
  s = s.replace(/rp\.?|idr/gi, "").replace(/\s+/g, "");
  if (s.startsWith("-")) {
    negative = !negative;
    s = s.slice(1);
  }
  if (!/^[0-9.,]+$/.test(s) || !/[0-9]/.test(s)) return null;

  const decimalSep = pickDecimalSeparator(s);
  if (decimalSep === undefined) return null;

  let intPart = s;
  let fracPart = "";
  if (decimalSep !== null) {
    const at = s.lastIndexOf(decimalSep);
    intPart = s.slice(0, at);
    fracPart = s.slice(at + 1);
    if (!/^\d+$/.test(fracPart)) return null;
  }
  const thousandsSep = decimalSep === null
    ? (s.includes(".") ? "." : ",")
    : decimalSep === ","
    ? "."
    : ",";
  if (decimalSep !== null && intPart.includes(decimalSep)) return null;
  if (intPart.includes(thousandsSep)) {
    const groups = intPart.split(thousandsSep);
    if (!/^\d{1,3}$/.test(groups[0]) || groups.slice(1).some((g) => !/^\d{3}$/.test(g))) {
      return null;
    }
    intPart = groups.join("");
  }
  if (!/^\d+$/.test(intPart)) return null;

  const amount = Math.round(Number(fracPart ? `${intPart}.${fracPart}` : intPart));
  return negative ? -amount : amount;
}

/**
 * Which of "." / "," is the decimal separator: null when there is none,
 * undefined when the string is ambiguous beyond repair.
 */
function pickDecimalSeparator(s: string): "." | "," | null | undefined {
  const dots = s.split(".").length - 1;
  const commas = s.split(",").length - 1;
  if (dots === 0 && commas === 0) return null;
  if (dots > 0 && commas > 0) {
    const last = s.lastIndexOf(".") > s.lastIndexOf(",") ? "." : ",";
    return (last === "." ? dots : commas) === 1 ? last : undefined;
  }
  const sep = dots > 0 ? "." : ",";
  const count = dots > 0 ? dots : commas;
  if (count > 1) return null; // repeated -> thousands separator
  const digitsAfter = s.length - s.indexOf(sep) - 1;
  return digitsAfter === 3 ? null : sep;
}

const ISO_RE =
  /^(\d{4})-(\d{1,2})-(\d{1,2})(?:[T ](\d{1,2}):(\d{2})(?::(\d{2})(?:\.\d+)?)?)?\s*(Z|[+-]\d{2}:?\d{2})?$/i;
const DAY_FIRST_RE =
  /^(\d{1,2})[/-](\d{1,2})[/-](\d{4})(?:[ T](\d{1,2})[:.](\d{2})(?:[:.](\d{2}))?)?$/;

/**
 * Normalizes a date/time to ISO 8601 with a +07:00 offset. Values without a
 * zone are read as Asia/Jakarta. Returns null when invalid.
 */
export function normalizeDateTime(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const s = value.trim();

  let y: number, mo: number, d: number, h = 0, mi = 0, sec = 0;
  let offsetMin = JAKARTA_OFFSET_MIN;

  const iso = ISO_RE.exec(s);
  const dayFirst = iso ? null : DAY_FIRST_RE.exec(s);
  if (iso) {
    [y, mo, d] = [+iso[1], +iso[2], +iso[3]];
    if (iso[4] !== undefined) [h, mi, sec] = [+iso[4], +iso[5], +(iso[6] ?? 0)];
    if (iso[7]) offsetMin = parseOffset(iso[7]);
  } else if (dayFirst) {
    [d, mo, y] = [+dayFirst[1], +dayFirst[2], +dayFirst[3]];
    if (dayFirst[4] !== undefined) {
      [h, mi, sec] = [+dayFirst[4], +dayFirst[5], +(dayFirst[6] ?? 0)];
    }
  } else {
    return null;
  }

  if (y < MIN_YEAR || y > MAX_YEAR) return null;
  if (mo < 1 || mo > 12 || d < 1 || d > daysInMonth(y, mo)) return null;
  if (h > 23 || mi > 59 || sec > 59) return null;

  const epochMs = Date.UTC(y, mo - 1, d, h, mi, sec) - offsetMin * 60_000;
  return formatJakarta(epochMs);
}

function parseOffset(zone: string): number {
  if (zone.toUpperCase() === "Z") return 0;
  const sign = zone.startsWith("-") ? -1 : 1;
  const digits = zone.slice(1).replace(":", "");
  return sign * (Number(digits.slice(0, 2)) * 60 + Number(digits.slice(2, 4)));
}

function daysInMonth(year: number, month: number): number {
  return new Date(Date.UTC(year, month, 0)).getUTCDate();
}

/** Formats an instant as YYYY-MM-DDTHH:MM:SS+07:00. */
export function formatJakarta(epochMs: number): string {
  const t = new Date(epochMs + JAKARTA_OFFSET_MIN * 60_000);
  const p = (n: number) => String(n).padStart(2, "0");
  return `${t.getUTCFullYear()}-${p(t.getUTCMonth() + 1)}-${p(t.getUTCDate())}` +
    `T${p(t.getUTCHours())}:${p(t.getUTCMinutes())}:${p(t.getUTCSeconds())}+07:00`;
}

function text(value: unknown): string | null {
  if (typeof value === "number" && Number.isFinite(value)) return String(value);
  if (typeof value !== "string") return null;
  const s = value.trim().replace(/\s+/g, " ");
  return s === "" ? null : s;
}

function moneyOrZero(value: unknown): number {
  return parseRupiah(value) ?? 0;
}

function quantity(value: unknown): number {
  const n = typeof value === "number"
    ? value
    : typeof value === "string"
    ? Number(value.trim().replace(",", "."))
    : Number.NaN;
  return Number.isFinite(n) && n > 0 ? n : 1;
}

function bcaFormat(value: unknown): BcaFormat | null {
  const key = typeof value === "string" ? value.toLowerCase().replace(/[^a-z]/g, "") : "";
  switch (key) {
    case "mbca":
      return "m-BCA";
    case "mybca":
      return "myBCA";
    case "klikbca":
      return "KlikBCA";
    default:
      return null;
  }
}

function asRecord(value: unknown): Record<string, unknown> {
  return value !== null && typeof value === "object" && !Array.isArray(value)
    ? value as Record<string, unknown>
    : {};
}

function items(value: unknown): DraftItem[] {
  if (!Array.isArray(value)) return [];
  const out: DraftItem[] = [];
  for (const entry of value) {
    const item = asRecord(entry);
    const amount = parseRupiah(item.amount);
    if (amount === null) continue;
    out.push({
      name: text(item.name) ?? "(tanpa nama)",
      qty: quantity(item.qty),
      unit_price: parseRupiah(item.unit_price),
      amount,
    });
  }
  return out;
}

function confidences(value: unknown): Draft["field_confidence"] {
  const raw = asRecord(value);
  const out: Partial<Record<ConfidenceField, number>> = {};
  for (const field of CONFIDENCE_FIELDS) {
    const n = raw[field];
    if (typeof n === "number" && Number.isFinite(n)) out[field] = Math.min(1, Math.max(0, n));
  }
  return out;
}

/** How a reference number is stored and compared: without spaces. Null when nothing is left. */
export function referenceKey(reference: string | null): string | null {
  return reference?.replace(/\s+/g, "") || null;
}

/** Normalizes Gemini's parsed JSON into a Draft. Accepts anything. */
export function normalizeDraft(raw: unknown): Draft {
  const r = asRecord(raw);
  const t = asRecord(r.transfer);
  const docType = DOC_TYPES.includes(r.doc_type as DocType) ? r.doc_type as DocType : "unknown";
  return {
    doc_type: docType,
    merchant_or_party: text(r.merchant_or_party),
    occurred_at: normalizeDateTime(r.occurred_at),
    currency: "IDR",
    items: items(r.items),
    discount: Math.abs(moneyOrZero(r.discount)),
    tax: moneyOrZero(r.tax),
    service_charge: moneyOrZero(r.service_charge),
    rounding: moneyOrZero(r.rounding),
    admin_fee: moneyOrZero(r.admin_fee),
    total: parseRupiah(r.total),
    reference_no: text(r.reference_no),
    payment_app: text(r.payment_app),
    transfer: {
      bca_format: bcaFormat(t.bca_format),
      to_account: text(t.to_account),
      to_name: text(t.to_name),
      to_bank: text(t.to_bank),
      note: text(t.note),
      transfer_service: text(t.transfer_service),
      status: text(t.status),
    },
    field_confidence: confidences(r.field_confidence),
  };
}
