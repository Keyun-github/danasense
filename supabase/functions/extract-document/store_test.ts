import { assertEquals, assertRejects } from "@std/assert";
import { createClient } from "npm:@supabase/supabase-js@2.121.0";
import { normalizeDraft } from "./normalize.ts";
import { type NewExtraction, StoreError, supabaseStore } from "./store.ts";

interface Seen {
  method: string;
  path: string;
  params: Record<string, string>;
  body: unknown;
}

/** A real client whose requests are recorded and answered with `reply`. */
function storeOn(reply: () => Response) {
  const seen: Seen[] = [];
  const fetchFn = (async (input: string | URL | Request, init?: RequestInit) => {
    const req = new Request(input, init);
    const url = new URL(req.url);
    const text = await req.text();
    seen.push({
      method: req.method,
      path: url.pathname,
      params: Object.fromEntries(url.searchParams),
      body: text ? JSON.parse(text) : null,
    });
    return reply();
  }) as typeof fetch;
  const client = createClient("http://supabase.test", "k", {
    global: { fetch: fetchFn },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  return { store: supabaseStore(client), seen };
}

const counted = (n: number) => () =>
  new Response(null, { status: 200, headers: { "content-range": `*/${n}` } });

for (
  const [method, fn] of [
    ["hasActiveWallet", "has_active_wallet"],
    ["hasActiveExpenseCategory", "has_active_expense_category"],
  ] as const
) {
  Deno.test(`${method} asks the database`, async () => {
    const { store, seen } = storeOn(() => Response.json(true));
    assertEquals(await store[method](), true);
    assertEquals([seen[0].method, seen[0].path], ["POST", `/rest/v1/rpc/${fn}`]);
    assertEquals(await storeOn(() => Response.json(false)).store[method](), false);
  });
}

Deno.test("countReadsSince counts extractions from that moment", async () => {
  const { store, seen } = storeOn(counted(7));
  assertEquals(await store.countReadsSince(new Date("2026-12-22T17:00:00Z")), 7);
  assertEquals([seen[0].method, seen[0].path, seen[0].params.created_at], [
    "HEAD",
    "/rest/v1/extractions",
    "gte.2026-12-22T17:00:00.000Z",
  ]);
});

Deno.test("paymentsNear looks for the same total, 5 minutes either way", async () => {
  const seenAt = "2026-12-23T05:36:00+00:00";
  const { store, seen } = storeOn(() =>
    Response.json([{ total_amount: 92900, occurred_at: seenAt }])
  );
  // searchParams would keep only one of the two occurred_at filters.
  assertEquals(await store.paymentsNear(new Date("2026-12-23T05:38:00Z"), 92900), [
    { total: 92900, occurred_at: seenAt },
  ]);
  assertEquals([seen[0].method, seen[0].path], ["GET", "/rest/v1/transactions"]);
  assertEquals([seen[0].params.type, seen[0].params.total_amount], [
    "in.(expense,transfer)",
    "eq.92900",
  ]);
});

Deno.test("paymentsNear sends both ends of the window", async () => {
  let url = "";
  const client = createClient("http://supabase.test", "k", {
    global: {
      fetch: ((input: string | URL | Request) => {
        url = decodeURIComponent(input instanceof Request ? input.url : String(input));
        return Promise.resolve(Response.json([]));
      }) as typeof fetch,
    },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  await supabaseStore(client).paymentsNear(new Date("2026-12-23T05:38:00Z"), 1);
  assertEquals(url.includes("occurred_at=gte.2026-12-23T05:33:00.000Z"), true, url);
  assertEquals(url.includes("occurred_at=lte.2026-12-23T05:43:00.000Z"), true, url);
});

Deno.test("totalsWithReference asks for that number", async () => {
  const { store, seen } = storeOn(() => Response.json([{ total_amount: 150000 }]));
  assertEquals(await store.totalsWithReference("R1"), [150000]);
  assertEquals([seen[0].method, seen[0].path, seen[0].params.reference_no], [
    "GET",
    "/rest/v1/transactions",
    "eq.R1",
  ]);
});

const ROW: NewExtraction = {
  doc_type: "receipt",
  model: "groq/qwen/qwen3.8-27b:none",
  raw_json: normalizeDraft({ doc_type: "receipt", total: 92900 }),
  warnings: ["DATE_SUSPICIOUS"],
};

Deno.test("saveExtraction inserts the row and returns its id", async () => {
  const { store, seen } = storeOn(() => Response.json({ id: "e1" }, { status: 201 }));
  assertEquals(await store.saveExtraction(ROW), "e1");
  assertEquals([seen[0].method, seen[0].path], ["POST", "/rest/v1/extractions"]);
  assertEquals(seen[0].body, JSON.parse(JSON.stringify(ROW)));
});

Deno.test("a database error keeps its code, never its message", async () => {
  const { store } = storeOn(() =>
    Response.json({ code: "42501", message: "secret text" }, { status: 403 })
  );
  const error = await assertRejects(() => store.saveExtraction(ROW), StoreError);
  assertEquals(error.code, "42501");
  assertEquals(JSON.stringify([error.message, error.stack]).includes("secret text"), false);
});

Deno.test("an error without a body uses the HTTP status", async () => {
  const { store } = storeOn(() => new Response(null, { status: 500 }));
  const error = await assertRejects(() => store.countReadsSince(new Date(0)), StoreError);
  assertEquals(error.code, "500");
});

Deno.test("a missing count is an error, not zero reads", async () => {
  const { store } = storeOn(() => new Response(null, { status: 200 }));
  const error = await assertRejects(() => store.countReadsSince(new Date(0)), StoreError);
  assertEquals(error.code, "no_count");
});

Deno.test("the duplicate checks do not wait for a database that is down", async () => {
  const { store, seen } = storeOn(() => new Response(null, { status: 503 }));
  await assertRejects(() => store.paymentsNear(new Date(0), 1), StoreError);
  await assertRejects(() => store.totalsWithReference("R1"), StoreError);
  assertEquals(seen.length, 2);
});
