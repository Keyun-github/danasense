import type { Draft } from "./schema.ts";

/** Four bullets (U+2022) and the last 4 digits, as banks print it. */
const MASK = "••••";
const KEPT_DIGITS = 4;
/** Never searched: a changed reference number would no longer recognise the same proof. */
const UNTOUCHED = ["reference_no", "occurred_at"];

/**
 * Decision D6: only the last 4 digits of the recipient's account are kept. The number is
 * hidden in every other text of the draft too, also when it is written with spaces or dashes.
 */
export function maskAccount(draft: Draft): Draft {
  const { to_account } = draft.transfer;
  if (to_account === null) return draft;

  const digits = to_account.replace(/\D/g, "");
  const masked = digits === "" ? null : MASK + digits.slice(-KEPT_DIGITS);
  const searched = digits.length > KEPT_DIGITS
    ? new RegExp(`(?<!\\d)${[...digits].join("[\\s.-]*")}(?!\\d)`, "g")
    : null;

  // Through JSON, so that a field added to the draft later is searched as well.
  const hidden: Draft = JSON.parse(JSON.stringify(draft, (key, value) => {
    if (searched === null || typeof value !== "string" || UNTOUCHED.includes(key)) return value;
    return value.replace(searched, masked!);
  }));
  return { ...hidden, transfer: { ...hidden.transfer, to_account: masked } };
}
