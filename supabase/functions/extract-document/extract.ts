// Entry point for document extraction: picks the client from the model spec.
// The Edge Function (Phase 4) reads the spec from the EXTRACT_MODEL secret and
// the key from API_KEY_ENV[provider]; tools/eval passes them in the same way.

import { extractWithGemini } from "./gemini.ts";
import { extractWithGroq } from "./groq.ts";
import type { BaseRequest, ExtractResponse, ModelSpec, Provider } from "./provider.ts";

/** Used when EXTRACT_MODEL is not set. Free tier; chosen by the user on 2026-12-23. */
export const DEFAULT_EXTRACT_MODEL = "groq/qwen/qwen3.8-27b:none";

/** Environment variable holding each provider's API key. */
export const API_KEY_ENV: Record<Provider, string> = {
  gemini: "GEMINI_API_KEY",
  groq: "GROQ_API_KEY",
};

export function extractDocument(spec: ModelSpec, req: BaseRequest): Promise<ExtractResponse> {
  const providerReq = { ...req, model: spec.model, level: spec.level };
  switch (spec.provider) {
    case "gemini":
      return extractWithGemini(providerReq);
    case "groq":
      return extractWithGroq(providerReq);
  }
}
