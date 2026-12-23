// Shared pieces of the model clients (Gemini, Groq): model specs, request and
// response types, error classification and the retry loop.
// Shared by the Edge Function and tools/eval. Never logs the image or the key.

import type { DocTypeHint } from "./schema.ts";

export type Provider = "gemini" | "groq";

/** Thinking / reasoning levels each provider accepts. */
export const LEVELS: Record<Provider, readonly string[]> = {
  gemini: ["minimal", "low", "medium", "high", "xhigh"],
  // Groq Qwen: none = instruct mode; the others switch thinking on.
  groq: ["none", "low", "medium", "high", "default"],
};

/** A parsed `[provider/]model[:level]` string. */
export interface ModelSpec {
  provider: Provider;
  model: string;
  level?: string;
  /** The spec as written (trimmed); used as the label in eval reports. */
  label: string;
}

/**
 * Parses `[provider/]model[:level]`. Without a known provider prefix the
 * model is a Gemini model, so `gemini-3.5-flash-lite:minimal` still works.
 * Groq model ids keep their own slash: `groq/qwen/qwen3.8-27b:none`.
 */
export function parseModelSpec(spec: string): ModelSpec {
  const label = spec.trim();
  let rest = label;
  let level: string | undefined;
  const colon = rest.lastIndexOf(":");
  if (colon >= 0) {
    level = rest.slice(colon + 1);
    rest = rest.slice(0, colon);
  }

  let provider: Provider = "gemini";
  for (const p of Object.keys(LEVELS) as Provider[]) {
    if (rest.startsWith(`${p}/`)) {
      provider = p;
      rest = rest.slice(p.length + 1);
      break;
    }
  }
  if (!rest) throw new Error(`Model kosong: "${label}"`);
  if (level !== undefined && !LEVELS[provider].includes(level)) {
    throw new Error(
      `Level tidak dikenal untuk ${provider}: ${level} (pilihan: ${LEVELS[provider].join(", ")})`,
    );
  }
  return { provider, model: rest, level, label };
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
  /** Provider's id for the call (interaction / completion id), if any. */
  responseId: string | null;
}

/**
 * network: no HTTP response. http: error status. quota: daily quota used up,
 * retrying today is pointless. output: the model answered but the answer is
 * unusable (not JSON, truncated, incomplete).
 */
export type ExtractErrorKind = "network" | "http" | "quota" | "output";

export class ExtractError extends Error {
  constructor(
    message: string,
    readonly kind: ExtractErrorKind,
    readonly status: number | null = null,
    /** How long the API asked us to wait before retrying, if it said. */
    readonly retryAfterMs: number | null = null,
  ) {
    super(message);
    this.name = "ExtractError";
  }

  get retryable(): boolean {
    if (this.kind === "network") return true;
    if (this.kind !== "http" || this.status === null) return false;
    return this.status === 429 || this.status >= 500;
  }
}

/** Upper bound for a single wait between retries; longer waits mean "come back tomorrow". */
export const MAX_RETRY_WAIT_MS = 90_000;

/**
 * Reads the wait the API asks for: Retry-After header (seconds), or text such
 * as "retry in 14s" (Gemini) / "try again in 7m12.5s" (Groq) in the body.
 */
export function retryAfterMs(header: string | null, body: string): number | null {
  const fromHeader = header !== null ? Number(header) : Number.NaN;
  if (Number.isFinite(fromHeader) && fromHeader >= 0) return Math.ceil(fromHeader * 1000);
  const match = /(?:retry|try again) in (?:(\d+)m)?(\d+(?:\.\d+)?)s/i.exec(body);
  if (!match) return null;
  const minutes = match[1] ? Number(match[1]) : 0;
  return Math.ceil((minutes * 60 + Number(match[2])) * 1000);
}

const PER_DAY = /per[ _-]?day|daily/i;

/** Turns a non-OK response into an ExtractError, spotting an exhausted daily quota. */
export function httpError(
  provider: string,
  status: number,
  body: string,
  retryAfterHeader: string | null,
): ExtractError {
  // For the person running tools/eval only. Never log it: Groq's failed_generation holds what
  // was read from the receipt.
  const detail = body.slice(0, 500);
  const wait = retryAfterMs(retryAfterHeader, body);
  const message = `${provider} HTTP ${status}: ${detail}`;
  if (status === 429 && ((wait !== null && wait > MAX_RETRY_WAIT_MS) || PER_DAY.test(body))) {
    return new ExtractError(message, "quota", status, wait);
  }
  return new ExtractError(message, "http", status, wait);
}

export function parseJsonOutput(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch {
    throw new ExtractError("Model output is not valid JSON", "output");
  }
}

export interface BaseRequest {
  apiKey: string;
  imageBase64: string;
  mimeType: string;
  docTypeHint: DocTypeHint;
  /** Injected in tests. */
  fetchFn?: typeof fetch;
  /** Per-attempt timeout. */
  timeoutMs?: number;
  /** Retries on 429 / 5xx / network errors. */
  maxRetries?: number;
  /** Longest wait before a retry. When the API asks for more, the error is thrown at once. */
  maxRetryWaitMs?: number;
  /** Injected in tests to skip backoff waits. */
  sleep?: (ms: number) => Promise<void>;
}

export interface ProviderRequest extends BaseRequest {
  model: string;
  /** Omit to use the model's default. */
  level?: string;
}

export const defaultSleep = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));

/**
 * Runs `attempt`, retrying retryable errors with exponential backoff (or the API's wait).
 * With `maxWaitMs`, an API that asks for a longer wait is not retried: trying again sooner
 * would fail in the same way.
 */
export async function withRetries<T>(
  attempt: () => Promise<T>,
  maxRetries: number,
  sleep: (ms: number) => Promise<void>,
  maxWaitMs?: number,
): Promise<T> {
  let lastError: ExtractError | null = null;
  for (let n = 0; n <= maxRetries; n++) {
    if (n > 0) {
      const backoff = 1000 * 2 ** (n - 1);
      await sleep(Math.min(MAX_RETRY_WAIT_MS, Math.max(backoff, lastError?.retryAfterMs ?? 0)));
    }
    try {
      return await attempt();
    } catch (e) {
      lastError = e instanceof ExtractError
        ? e
        : new ExtractError(`Network error: ${(e as Error).message}`, "network");
      if (!lastError.retryable) throw lastError;
      if (maxWaitMs !== undefined && (lastError.retryAfterMs ?? 0) > maxWaitMs) throw lastError;
    }
  }
  throw lastError!;
}
