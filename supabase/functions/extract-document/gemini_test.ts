import { assertEquals, assertRejects } from "@std/assert";
import { buildRequestBody, extractWithGemini } from "./gemini.ts";
import { ExtractError, type ProviderRequest } from "./provider.ts";
import { GEMINI_PER_DAY_BODY } from "./test_fixtures.ts";

function interaction(text: string, extra: Record<string, unknown> = {}) {
  return {
    id: "int_1",
    status: "completed",
    steps: [
      { type: "thought", content: [] },
      { type: "model_output", content: [{ type: "text", text }] },
    ],
    usage: {
      total_input_tokens: 1200,
      total_output_tokens: 300,
      total_thought_tokens: 50,
      total_cached_tokens: 0,
    },
    ...extra,
  };
}

function baseReq(fetchFn: typeof fetch): ProviderRequest {
  return {
    apiKey: "test-key",
    model: "gemini-helium",
    level: "minimal",
    imageBase64: "AAAA",
    mimeType: "image/jpeg",
    docTypeHint: "auto",
    fetchFn,
    sleep: () => Promise.resolve(),
  };
}

Deno.test("buildRequestBody: stateless, structured JSON, text before image", () => {
  const body = buildRequestBody(baseReq(fetch));
  assertEquals(body.model, "gemini-helium");
  assertEquals(body.store, false);
  const input = body.input as Array<Record<string, unknown>>;
  assertEquals(input[0].type, "text");
  assertEquals(input[1], { type: "image", data: "AAAA", mime_type: "image/jpeg" });
  const format = body.response_format as Record<string, unknown>;
  assertEquals(format.mime_type, "application/json");
  assertEquals(body.generation_config, { seed: 0, thinking_level: "minimal" });

  const noThinking = buildRequestBody({ ...baseReq(fetch), level: undefined });
  assertEquals(noThinking.generation_config, { seed: 0 });
});

Deno.test("extractWithGemini: parses output text and usage; sends key in header", async () => {
  let seen: Request | null = null;
  const fetchFn = ((input: string, init: RequestInit) => {
    seen = new Request(input, init);
    return Promise.resolve(Response.json(interaction('{"doc_type":"receipt","total":25000}')));
  }) as typeof fetch;

  const result = await extractWithGemini(baseReq(fetchFn));
  assertEquals(result.raw, { doc_type: "receipt", total: 25000 });
  assertEquals(result.usage, { input: 1200, output: 300, thought: 50, cached: 0 });
  assertEquals(result.responseId, "int_1");
  assertEquals(seen!.headers.get("x-goog-api-key"), "test-key");
  assertEquals(new URL(seen!.url).search, ""); // key never in the URL
});

Deno.test("extractWithGemini: retries 429/5xx then succeeds", async () => {
  const statuses = [429, 503];
  let calls = 0;
  const fetchFn = (() => {
    calls++;
    const status = statuses.shift();
    return Promise.resolve(
      status ? new Response("busy", { status }) : Response.json(interaction('{"total":1}')),
    );
  }) as typeof fetch;

  const result = await extractWithGemini(baseReq(fetchFn));
  assertEquals(result.raw, { total: 1 });
  assertEquals(calls, 3);
});

Deno.test("extractWithGemini: 429 waits as long as the API asks", async () => {
  const waits: number[] = [];
  const responses = [
    new Response(
      '{"error":{"message":"Rate limit exceeded (limit: 5 requests per minute on Free Tier). Please retry in 14s or upgrade."}}',
      { status: 429 },
    ),
    new Response("busy", { status: 429, headers: { "Retry-After": "3" } }),
    Response.json(interaction('{"total":1}')),
  ];
  const fetchFn = (() => Promise.resolve(responses.shift()!)) as typeof fetch;

  const result = await extractWithGemini({
    ...baseReq(fetchFn),
    sleep: (ms) => {
      waits.push(ms);
      return Promise.resolve();
    },
  });
  assertEquals(result.raw, { total: 1 });
  assertEquals(waits, [14_000, 3_000]);
});

Deno.test("extractWithGemini: 400 is not retried", async () => {
  let calls = 0;
  const fetchFn = (() => {
    calls++;
    return Promise.resolve(new Response("bad schema", { status: 400 }));
  }) as typeof fetch;

  const error = await assertRejects(() => extractWithGemini(baseReq(fetchFn)), ExtractError);
  assertEquals(error.status, 400);
  assertEquals(calls, 1);
});

Deno.test("extractWithGemini: gives up after maxRetries", async () => {
  let calls = 0;
  const fetchFn = (() => {
    calls++;
    return Promise.reject(new TypeError("connection reset"));
  }) as typeof fetch;

  await assertRejects(
    () => extractWithGemini({ ...baseReq(fetchFn), maxRetries: 1 }),
    ExtractError,
    "Network error",
  );
  assertEquals(calls, 2);
});

Deno.test("extractWithGemini: incomplete status and invalid JSON are errors", async () => {
  const incomplete = (() =>
    Promise.resolve(
      Response.json(interaction("{", { status: "incomplete" })),
    )) as typeof fetch;
  await assertRejects(() => extractWithGemini(baseReq(incomplete)), ExtractError, "incomplete");

  const notJson = (() => Promise.resolve(Response.json(interaction("hello")))) as typeof fetch;
  await assertRejects(() => extractWithGemini(baseReq(notJson)), ExtractError, "not valid JSON");
});

Deno.test("extractWithGemini: daily quota is not retried", async () => {
  let calls = 0;
  const fetchFn = (() => {
    calls++;
    return Promise.resolve(new Response(GEMINI_PER_DAY_BODY, { status: 429 }));
  }) as typeof fetch;

  const error = await assertRejects(() => extractWithGemini(baseReq(fetchFn)), ExtractError);
  assertEquals(error.kind, "quota");
  assertEquals(calls, 1);
});

Deno.test("extractWithGemini: bad responses are output errors", async () => {
  const noSteps = (() => Promise.resolve(Response.json({ id: "x" }))) as typeof fetch;
  const error = await assertRejects(() => extractWithGemini(baseReq(noSteps)), ExtractError);
  assertEquals(error.kind, "output");
});

Deno.test("extractWithGemini: passes maxRetryWaitMs on", async () => {
  let calls = 0;
  const fetchFn = (() => {
    calls++;
    return Promise.resolve(new Response("busy", { status: 429, headers: { "retry-after": "20" } }));
  }) as typeof fetch;
  await assertRejects(
    () => extractWithGemini({ ...baseReq(fetchFn), maxRetryWaitMs: 10_000 }),
    ExtractError,
  );
  assertEquals(calls, 1);
});
