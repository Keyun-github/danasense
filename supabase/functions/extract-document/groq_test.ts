import { assertEquals, assertRejects } from "@std/assert";
import { buildGroqBody, extractWithGroq } from "./groq.ts";
import { SYSTEM_INSTRUCTION } from "./prompt.ts";
import { ExtractError, type ProviderRequest } from "./provider.ts";
import { STRICT_EXTRACTION_SCHEMA } from "./schema.ts";
import { GROQ_PER_DAY_BODY, GROQ_PER_MINUTE_BODY } from "./test_fixtures.ts";

function completion(content: string | null, finishReason = "stop") {
  return {
    id: "chatcmpl_1",
    choices: [{ message: { role: "assistant", content }, finish_reason: finishReason }],
    usage: {
      prompt_tokens: 3100,
      completion_tokens: 420,
      completion_tokens_details: { reasoning_tokens: 120 },
      prompt_tokens_details: { cached_tokens: 0 },
    },
  };
}

function baseReq(fetchFn: typeof fetch): ProviderRequest {
  return {
    apiKey: "test-key",
    model: "qwen/qwen3.8-27b",
    level: "none",
    imageBase64: "AAAA",
    mimeType: "image/jpeg",
    docTypeHint: "auto",
    fetchFn,
    sleep: () => Promise.resolve(),
  };
}

Deno.test("buildGroqBody: system prompt, text then image, strict schema", () => {
  const body = buildGroqBody(baseReq(fetch));
  assertEquals(body.model, "qwen/qwen3.8-27b");
  const messages = body.messages as Array<Record<string, unknown>>;
  assertEquals(messages[0], { role: "system", content: SYSTEM_INSTRUCTION });
  assertEquals(messages[1].role, "user");
  const content = messages[1].content as Array<Record<string, unknown>>;
  assertEquals(content[0].type, "text");
  assertEquals(content[1], {
    type: "image_url",
    image_url: { url: "data:image/jpeg;base64,AAAA" },
  });
  assertEquals(body.response_format, {
    type: "json_schema",
    json_schema: { name: "extraction", strict: true, schema: STRICT_EXTRACTION_SCHEMA },
  });
  assertEquals(body.temperature, 0);
  assertEquals(body.seed, 0);
});

Deno.test("buildGroqBody: reasoning settings follow the level", () => {
  const none = buildGroqBody(baseReq(fetch));
  assertEquals(none.reasoning_effort, "none");
  assertEquals("reasoning_format" in none, false);

  const low = buildGroqBody({ ...baseReq(fetch), level: "low" });
  assertEquals([low.reasoning_effort, low.reasoning_format], ["low", "hidden"]);

  const unset = buildGroqBody({ ...baseReq(fetch), level: undefined });
  assertEquals("reasoning_effort" in unset, false);
  assertEquals(unset.reasoning_format, "hidden");
});

Deno.test("extractWithGroq: parses content and usage; key only in Authorization", async () => {
  let seen: Request | null = null;
  let sentBody = "";
  const fetchFn = ((input: string, init: RequestInit) => {
    seen = new Request(input, init);
    sentBody = init.body as string;
    return Promise.resolve(Response.json(completion('{"doc_type":"receipt","total":25000}')));
  }) as typeof fetch;

  const result = await extractWithGroq(baseReq(fetchFn));
  assertEquals(result.raw, { doc_type: "receipt", total: 25000 });
  assertEquals(result.usage, { input: 3100, output: 300, thought: 120, cached: 0 });
  assertEquals(result.responseId, "chatcmpl_1");
  assertEquals(seen!.headers.get("Authorization"), "Bearer test-key");
  assertEquals(new URL(seen!.url).search, "");
  assertEquals(sentBody.includes("test-key"), false);
});

Deno.test("extractWithGroq: TPM 429 waits retry-after, then succeeds", async () => {
  const waits: number[] = [];
  const responses = [
    new Response(GROQ_PER_MINUTE_BODY, { status: 429, headers: { "retry-after": "20" } }),
    Response.json(completion('{"total":1}')),
  ];
  const fetchFn = (() => Promise.resolve(responses.shift()!)) as typeof fetch;

  const result = await extractWithGroq({
    ...baseReq(fetchFn),
    sleep: (ms) => {
      waits.push(ms);
      return Promise.resolve();
    },
  });
  assertEquals(result.raw, { total: 1 });
  assertEquals(waits, [20_000]);
});

Deno.test("extractWithGroq: daily limit stops without retry", async () => {
  let calls = 0;
  const fetchFn = (() => {
    calls++;
    return Promise.resolve(new Response(GROQ_PER_DAY_BODY, { status: 429 }));
  }) as typeof fetch;

  const error = await assertRejects(() => extractWithGroq(baseReq(fetchFn)), ExtractError);
  assertEquals(error.kind, "quota");
  assertEquals(calls, 1);
});

Deno.test("extractWithGroq: truncated or empty output is an output error", async () => {
  const respond = (body: unknown) => (() => Promise.resolve(Response.json(body))) as typeof fetch;

  const truncated = await assertRejects(
    () => extractWithGroq(baseReq(respond(completion('{"items":[', "length")))),
    ExtractError,
    "truncated",
  );
  assertEquals(truncated.kind, "output");

  const empty = await assertRejects(
    () => extractWithGroq(baseReq(respond(completion(null)))),
    ExtractError,
  );
  assertEquals(empty.kind, "output");

  const notJson = await assertRejects(
    () => extractWithGroq(baseReq(respond(completion("hello")))),
    ExtractError,
    "not valid JSON",
  );
  assertEquals(notJson.kind, "output");
});

Deno.test("extractWithGroq: passes maxRetryWaitMs on", async () => {
  let calls = 0;
  const fetchFn = (() => {
    calls++;
    return Promise.resolve(new Response("busy", { status: 429, headers: { "retry-after": "20" } }));
  }) as typeof fetch;
  await assertRejects(
    () => extractWithGroq({ ...baseReq(fetchFn), maxRetryWaitMs: 10_000 }),
    ExtractError,
  );
  assertEquals(calls, 1);
});
