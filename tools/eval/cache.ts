// Per-document cache of model answers, so an eval stopped by a daily quota can
// resume the next day without paying for documents it already finished.
// Stores the model's raw JSON, token counts and latency: never the image or the
// API key. Lives under tools/eval/out/ (git-ignored: it holds personal data).

import { encodeHex } from "@std/encoding/hex";
import {
  buildRequestBody,
  GEMINI_API_REVISION,
  GEMINI_ENDPOINT,
} from "../../supabase/functions/extract-document/gemini.ts";
import { buildGroqBody, GROQ_ENDPOINT } from "../../supabase/functions/extract-document/groq.ts";
import { PROMPT_VERSION } from "../../supabase/functions/extract-document/prompt.ts";
import type {
  ModelSpec,
  ProviderRequest,
  TokenUsage,
} from "../../supabase/functions/extract-document/provider.ts";
import type { DocTypeHint } from "../../supabase/functions/extract-document/schema.ts";

export const CACHE_DIR = "tools/eval/out/cache";

export interface CachedCall {
  /** Model JSON before normalizeDraft(); null when the answer was unusable. */
  raw: unknown | null;
  /** Message of an unusable answer (ExtractError kind "output"), else null. */
  error: string | null;
  usage: TokenUsage | null;
  latencyMs: number | null;
  createdAt: string;
}

/**
 * The request each provider would send, without the image and the key. Any change to it
 * (prompt, schema, sampling settings, endpoint, API revision) changes the cache key, so a fix
 * to a client never reuses answers produced by the old request.
 */
export function promptMaterial(spec: ModelSpec, hint: DocTypeHint): string {
  const req: ProviderRequest = {
    model: spec.model,
    level: spec.level,
    apiKey: "",
    imageBase64: "",
    mimeType: "",
    docTypeHint: hint,
  };
  const request = spec.provider === "groq"
    ? { endpoint: GROQ_ENDPOINT, body: buildGroqBody(req) }
    : { endpoint: GEMINI_ENDPOINT, apiRevision: GEMINI_API_REVISION, body: buildRequestBody(req) };
  return JSON.stringify({ promptVersion: PROMPT_VERSION, ...request });
}

async function sha256Hex(data: Uint8Array | string): Promise<string> {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : data;
  // Copy so the buffer is a plain ArrayBuffer, as BufferSource requires.
  return encodeHex(new Uint8Array(await crypto.subtle.digest("SHA-256", new Uint8Array(bytes))));
}

/** Changes whenever the image, model, level, hint or anything else in the request changes. */
export async function cacheKey(
  imageBytes: Uint8Array,
  spec: ModelSpec,
  hint: DocTypeHint,
  material: string = promptMaterial(spec, hint),
): Promise<string> {
  return sha256Hex(JSON.stringify({
    image: await sha256Hex(imageBytes),
    provider: spec.provider,
    model: spec.model,
    level: spec.level ?? null,
    hint,
    material,
  }));
}

/** Missing, unreadable or half-written entries are a miss, never an error. */
export async function readCache(dir: string, key: string): Promise<CachedCall | null> {
  try {
    const value = JSON.parse(await Deno.readTextFile(`${dir}/${key}.json`));
    return value && typeof value === "object" && "raw" in value ? value as CachedCall : null;
  } catch {
    return null;
  }
}

/** Writes via a temp file + rename so an interrupted run never leaves a half-written entry. */
export async function writeCache(dir: string, key: string, value: CachedCall): Promise<void> {
  await Deno.mkdir(dir, { recursive: true });
  const tmp = `${dir}/${key}.json.tmp`;
  await Deno.writeTextFile(tmp, JSON.stringify(value));
  await Deno.rename(tmp, `${dir}/${key}.json`);
}
