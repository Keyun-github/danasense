// Minimal Groq client (OpenAI-compatible chat completions) for document
// extraction with Qwen 3.8 27B. Shared by the Edge Function and tools/eval.
// Never logs the image or the key.
//
// Docs (checked 2026-12-18):
// - https://console.groq.com/docs/vision: image as {type: "image_url", image_url: {url: data URL}},
//   max 3 images, each image counts as 2048 input tokens.
// - https://console.groq.com/docs/structured-outputs: response_format json_schema with
//   strict: true (constrained decoding) is supported on qwen/qwen3.8-27b; every object needs
//   additionalProperties: false and every property must be required.
// - https://console.groq.com/docs/model/qwen/qwen3.8-27b: reasoning_effort "none" = instruct
//   mode, "low" | "medium" | "high" | "default" = thinking; reasoning_format "hidden" returns
//   only the final answer.
// - https://console.groq.com/docs/your-data: Groq states it does not retain inference
//   inputs by default and does not train on them.

import { buildUserPrompt, SYSTEM_INSTRUCTION } from "./prompt.ts";
import {
  defaultSleep,
  ExtractError,
  type ExtractResponse,
  httpError,
  parseJsonOutput,
  type ProviderRequest,
  type TokenUsage,
  withRetries,
} from "./provider.ts";
import { STRICT_EXTRACTION_SCHEMA } from "./schema.ts";

export const GROQ_ENDPOINT = "https://api.groq.com/openai/v1/chat/completions";

export function buildGroqBody(req: ProviderRequest): Record<string, unknown> {
  const body: Record<string, unknown> = {
    model: req.model,
    messages: [
      { role: "system", content: SYSTEM_INSTRUCTION },
      {
        role: "user",
        content: [
          { type: "text", text: buildUserPrompt(req.docTypeHint) },
          {
            type: "image_url",
            image_url: { url: `data:${req.mimeType};base64,${req.imageBase64}` },
          },
        ],
      },
    ],
    response_format: {
      type: "json_schema",
      json_schema: { name: "extraction", strict: true, schema: STRICT_EXTRACTION_SCHEMA },
    },
    temperature: 0,
    seed: 0,
  };
  if (req.level) body.reasoning_effort = req.level;
  // Thinking text must not end up in the JSON answer.
  if (req.level !== "none") body.reasoning_format = "hidden";
  return body;
}

function readUsage(completion: unknown): TokenUsage {
  const u = (completion as { usage?: Record<string, unknown> })?.usage ?? {};
  const n = (v: unknown) => (typeof v === "number" && Number.isFinite(v) ? v : 0);
  const details = (v: unknown) => (v && typeof v === "object" ? v as Record<string, unknown> : {});
  const reasoning = n(details(u.completion_tokens_details).reasoning_tokens);
  return {
    input: n(u.prompt_tokens),
    output: Math.max(0, n(u.completion_tokens) - reasoning),
    thought: reasoning,
    cached: n(details(u.prompt_tokens_details).cached_tokens),
  };
}

export function extractWithGroq(req: ProviderRequest): Promise<ExtractResponse> {
  const fetchFn = req.fetchFn ?? fetch;
  const body = JSON.stringify(buildGroqBody(req));
  return withRetries(
    () => attemptOnce(fetchFn, req, body),
    req.maxRetries ?? 2,
    req.sleep ?? defaultSleep,
    req.maxRetryWaitMs,
  );
}

async function attemptOnce(
  fetchFn: typeof fetch,
  req: ProviderRequest,
  body: string,
): Promise<ExtractResponse> {
  const res = await fetchFn(GROQ_ENDPOINT, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Authorization": `Bearer ${req.apiKey}`,
    },
    body,
    signal: AbortSignal.timeout(req.timeoutMs ?? 60_000),
  });

  if (!res.ok) {
    throw httpError("Groq", res.status, await res.text(), res.headers.get("retry-after"));
  }

  const completion = await res.json();
  const choice = (completion as { choices?: Array<Record<string, unknown>> }).choices?.[0];
  if (choice?.finish_reason === "length") {
    throw new ExtractError("Groq output truncated (finish_reason length)", "output", res.status);
  }
  const content = (choice?.message as { content?: unknown } | undefined)?.content;
  if (typeof content !== "string") {
    throw new ExtractError("Groq response has no text output", "output", res.status);
  }

  return {
    raw: parseJsonOutput(content),
    usage: readUsage(completion),
    responseId: (completion as { id?: string }).id ?? null,
  };
}
