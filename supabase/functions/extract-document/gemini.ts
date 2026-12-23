// Minimal Gemini client (Interactions API, REST) for document extraction.
// Shared by the Edge Function and tools/eval. Never logs the image or the key.
// Model specs, error classification and the retry loop live in provider.ts.
//
// Docs (checked 2026-12-19): https://aistudio.google.com/docs/structured-output
// - POST /v1beta/interactions with response_format {type, mime_type, schema}
// - image input: {type: "image", data: <base64>, mime_type}
// - store: false so receipts are not kept on Google's side (default keeps 55 days)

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
import { EXTRACTION_SCHEMA } from "./schema.ts";

export const GEMINI_ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/interactions";
export const GEMINI_API_REVISION = "2026-05-20";

export function buildRequestBody(req: ProviderRequest): Record<string, unknown> {
  const generationConfig: Record<string, unknown> = { seed: 0 };
  if (req.level) generationConfig.thinking_level = req.level;
  return {
    model: req.model,
    store: false,
    system_instruction: SYSTEM_INSTRUCTION,
    input: [
      { type: "text", text: buildUserPrompt(req.docTypeHint) },
      { type: "image", data: req.imageBase64, mime_type: req.mimeType },
    ],
    response_format: {
      type: "text",
      mime_type: "application/json",
      schema: EXTRACTION_SCHEMA,
    },
    generation_config: generationConfig,
  };
}

/** Pulls the model's JSON text out of an Interaction resource. */
export function extractOutputText(interaction: unknown): string {
  const steps = (interaction as { steps?: unknown })?.steps;
  if (!Array.isArray(steps)) throw new ExtractError("Response has no steps", "output");
  const texts: string[] = [];
  for (const step of steps) {
    if (step?.type !== "model_output" || !Array.isArray(step.content)) continue;
    for (const block of step.content) {
      if (block?.type === "text" && typeof block.text === "string") texts.push(block.text);
    }
  }
  if (texts.length === 0) throw new ExtractError("Response has no text output", "output");
  return texts.join("");
}

function readUsage(interaction: unknown): TokenUsage {
  const u = (interaction as { usage?: Record<string, unknown> })?.usage ?? {};
  const n = (v: unknown) => (typeof v === "number" && Number.isFinite(v) ? v : 0);
  return {
    input: n(u.total_input_tokens),
    output: n(u.total_output_tokens),
    thought: n(u.total_thought_tokens),
    cached: n(u.total_cached_tokens),
  };
}

export function extractWithGemini(req: ProviderRequest): Promise<ExtractResponse> {
  const fetchFn = req.fetchFn ?? fetch;
  const body = JSON.stringify(buildRequestBody(req));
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
  const res = await fetchFn(GEMINI_ENDPOINT, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "x-goog-api-key": req.apiKey,
      "Api-Revision": GEMINI_API_REVISION,
    },
    body,
    signal: AbortSignal.timeout(req.timeoutMs ?? 60_000),
  });

  if (!res.ok) {
    throw httpError("Gemini", res.status, await res.text(), res.headers.get("Retry-After"));
  }

  const interaction = await res.json();
  const status = (interaction as { status?: string }).status;
  if (status && status !== "completed") {
    throw new ExtractError(`Interaction status ${status}`, "output", res.status);
  }

  return {
    raw: parseJsonOutput(extractOutputText(interaction)),
    usage: readUsage(interaction),
    responseId: (interaction as { id?: string }).id ?? null,
  };
}
