import { assertEquals } from "@std/assert";
import { DEFAULT_EXTRACT_MODEL, extractDocument } from "./extract.ts";
import { GEMINI_ENDPOINT } from "./gemini.ts";
import { GROQ_ENDPOINT } from "./groq.ts";
import { type BaseRequest, parseModelSpec } from "./provider.ts";

function recordingFetch(seen: { url: string; body: Record<string, unknown> }[]) {
  return ((input: string, init: RequestInit) => {
    seen.push({ url: input, body: JSON.parse(init.body as string) });
    const reply = input === GEMINI_ENDPOINT
      ? {
        status: "completed",
        steps: [{ type: "model_output", content: [{ type: "text", text: '{"total":1}' }] }],
      }
      : { choices: [{ message: { content: '{"total":1}' }, finish_reason: "stop" }] };
    return Promise.resolve(Response.json(reply));
  }) as typeof fetch;
}

Deno.test("extractDocument routes by provider", async () => {
  const seen: { url: string; body: Record<string, unknown> }[] = [];
  const req: BaseRequest = {
    apiKey: "k",
    imageBase64: "AAAA",
    mimeType: "image/jpeg",
    docTypeHint: "auto",
    fetchFn: recordingFetch(seen),
  };

  await extractDocument(parseModelSpec("gemini-3.5-flash-lite:minimal"), req);
  assertEquals(seen[0].url, GEMINI_ENDPOINT);
  assertEquals(seen[0].body.model, "gemini-3.5-flash-lite");
  assertEquals(
    (seen[0].body.generation_config as Record<string, unknown>).thinking_level,
    "minimal",
  );

  await extractDocument(parseModelSpec("groq/qwen/qwen3.8-27b:none"), req);
  assertEquals(seen[1].url, GROQ_ENDPOINT);
  assertEquals(seen[1].body.model, "qwen/qwen3.8-27b");
  assertEquals(seen[1].body.reasoning_effort, "none");
});

Deno.test("DEFAULT_EXTRACT_MODEL is Groq Qwen in instruct mode", () => {
  const { provider, model, level } = parseModelSpec(DEFAULT_EXTRACT_MODEL);
  assertEquals([provider, model, level], ["groq", "qwen/qwen3.8-27b", "none"]);
});
