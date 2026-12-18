// Minimal Gemini client (Interactions API, REST) for document extraction.
// Shared by the Edge Function and tools/eval. Never logs the image or the key.
//
// Docs (checked 2026-12-19): https://aistudio.google.com/docs/structured-output
// - POST /v1beta/interactions with response_format {type, mime_type, schema}
// - image input: {type: "image", data: <base64>, mime_type}
// - store: false so receipts are not kept on Google's side (default keeps 55 days)

import { buildUserPrompt, SYSTEM_INSTRUCTION } from "./prompt.ts";
import { type DocTypeHint, EXTRACTION_SCHEMA } from "./schema.ts";

export const GEMINI_ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/interactions";
export const GEMINI_API_REVISION = "2026-05-20";
export const DEFAULT_GEMINI_MODEL = "gemini-helium";

export type ThinkingLevel = "minimal" | "low" | "medium" | "high" | "xhigh";

export interface ExtractRequest {
  apiKey: string;
  model: string;
  /** Omit to use the model's default. */
  thinkingLevel?: ThinkingLevel;
  imageBase64: string;
  mimeType: string;
  docTypeHint: DocTypeHint;
  /** Injected in tests. */
  fetchFn?: typeof fetch;
  /** Per-attempt timeout. */
  timeoutMs?: number;
  /** Retries on 429 / 5xx / network errors. */
  maxRetries?: number;
  /** Injected in tests to skip backoff waits. */
  sleep?: (ms: number) => Promise<void>;
}

export interface TokenUsage {
  input: number;
  output: number;
  thought: number;
  cached: number;
}

export interface ExtractResponse {
  /** Parsed JSON from the model; still needs normalizeDraft(). */
  raw: unknown;
  usage: TokenUsage;
  interactionId: string | null;
}

export class GeminiError extends Error {
  constructor(
    message: string,
    readonly status: number | null,
    readonly retryable: boolean,
    /** How long the API asked us to wait before retrying, if it said. */
    readonly retryAfterMs: number | null = null,
  ) {
    super(message);
    this.name = "GeminiError";
  }
}

export function buildRequestBody(req: ExtractRequest): Record<string, unknown> {
  const generationConfig: Record<string, unknown> = { seed: 0 };
  if (req.thinkingLevel) generationConfig.thinking_level = req.thinkingLevel;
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
  if (!Array.isArray(steps)) throw new GeminiError("Response has no steps", null, false);
  const texts: string[] = [];
  for (const step of steps) {
    if (step?.type !== "model_output" || !Array.isArray(step.content)) continue;
    for (const block of step.content) {
      if (block?.type === "text" && typeof block.text === "string") texts.push(block.text);
    }
  }
  if (texts.length === 0) throw new GeminiError("Response has no text output", null, false);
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

/** Upper bound for a single wait between retries. */
export const MAX_RETRY_WAIT_MS = 90_000;

/** Reads the wait the API asks for: Retry-After header, or "retry in 14s" in the body. */
export function retryAfterMs(header: string | null, body: string): number | null {
  const fromHeader = header !== null ? Number(header) : Number.NaN;
  if (Number.isFinite(fromHeader) && fromHeader >= 0) return Math.ceil(fromHeader * 1000);
  const match = /retry in (\d+(?:\.\d+)?)\s*s/i.exec(body);
  return match ? Math.ceil(Number(match[1]) * 1000) : null;
}

const defaultSleep = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));

export async function extractDocument(req: ExtractRequest): Promise<ExtractResponse> {
  const fetchFn = req.fetchFn ?? fetch;
  const sleep = req.sleep ?? defaultSleep;
  const maxRetries = req.maxRetries ?? 2;
  const body = JSON.stringify(buildRequestBody(req));

  let lastError: GeminiError | null = null;
  for (let attempt = 0; attempt <= maxRetries; attempt++) {
    if (attempt > 0) {
      const backoff = 1000 * 2 ** (attempt - 1);
      await sleep(Math.min(MAX_RETRY_WAIT_MS, Math.max(backoff, lastError?.retryAfterMs ?? 0)));
    }
    try {
      return await attemptOnce(fetchFn, req, body);
    } catch (e) {
      lastError = e instanceof GeminiError
        ? e
        : new GeminiError(`Network error: ${(e as Error).message}`, null, true);
      if (!lastError.retryable) throw lastError;
    }
  }
  throw lastError!;
}

async function attemptOnce(
  fetchFn: typeof fetch,
  req: ExtractRequest,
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
    // Error bodies from the API do not echo the request, so they are safe to surface.
    const detail = (await res.text()).slice(0, 500);
    const retryable = res.status === 429 || res.status >= 500;
    throw new GeminiError(
      `Gemini HTTP ${res.status}: ${detail}`,
      res.status,
      retryable,
      retryAfterMs(res.headers.get("Retry-After"), detail),
    );
  }

  const interaction = await res.json();
  const status = (interaction as { status?: string }).status;
  if (status && status !== "completed") {
    throw new GeminiError(`Interaction status ${status}`, res.status, false);
  }

  const text = extractOutputText(interaction);
  let raw: unknown;
  try {
    raw = JSON.parse(text);
  } catch {
    throw new GeminiError("Model output is not valid JSON", res.status, false);
  }
  return {
    raw,
    usage: readUsage(interaction),
    interactionId: (interaction as { id?: string }).id ?? null,
  };
}
