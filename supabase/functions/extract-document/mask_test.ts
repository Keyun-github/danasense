import { assertEquals } from "@std/assert";
import { maskAccount } from "./mask.ts";
import { normalizeDraft } from "./normalize.ts";
import type { Draft } from "./schema.ts";

function proof(to_account: string | null, fields: Record<string, unknown> = {}): Draft {
  const { transfer, ...rest } = fields;
  return normalizeDraft({
    doc_type: "bca_transfer",
    merchant_or_party: "BUDI",
    occurred_at: "2026-12-23T12:40:00",
    total: 250000,
    reference_no: "REF1",
    transfer: { to_account, to_name: "BUDI", ...(transfer as object | undefined) },
    ...rest,
  });
}

Deno.test("the account number is hidden wherever it is written", () => {
  const note = (text: string) => ({ transfer: { note: text } });
  const cases: [string, Record<string, unknown>, string, Record<string, unknown>][] = [
    ["1234567890", note("bayar kos 1234567890"), "••••7890", note("bayar kos ••••7890")],
    ["1234567890", note("1234567890, 1234567890"), "••••7890", note("••••7890, ••••7890")],
    [
      "123-456 7890",
      { merchant_or_party: "1234567890 BUDI" },
      "••••7890",
      { merchant_or_party: "••••7890 BUDI" },
    ],
    [
      "1234567890",
      { transfer: { to_name: "BUDI 1234 567 890" } },
      "••••7890",
      { transfer: { to_name: "BUDI ••••7890" } },
    ],
    // Part of a longer number.
    ["1234567890", note("inv 912345678901"), "••••7890", note("inv 912345678901")],
    // 4 digits or fewer are not searched for.
    ["****7890", note("kamar 7890"), "••••7890", note("kamar 7890")],
  ];
  for (const [account, fields, masked, expected] of cases) {
    // The expected draft is built the same way, so every other field must be unchanged.
    assertEquals(maskAccount(proof(account, fields)), proof(masked, expected), account);
  }
});

Deno.test("text that is not an account number is dropped", () => {
  assertEquals(maskAccount(proof("BUDI")), proof(null));
});

Deno.test("a draft without an account number is not changed", () => {
  const draft = proof(null, { transfer: { note: "bayar kos 1234567890" } });
  assertEquals(maskAccount(draft), draft);
});

Deno.test("the reference number and the time are never changed", () => {
  // As digits the account number is also the date.
  const draft = maskAccount(proof("20261223", { reference_no: "20261223" }));
  assertEquals([draft.reference_no, draft.occurred_at], ["20261223", "2026-12-23T12:40:00+07:00"]);
  assertEquals(draft.transfer.to_account, "••••1223");
});
