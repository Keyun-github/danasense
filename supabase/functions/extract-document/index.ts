// Edge Function extract-document: reads a photo of a receipt with AI.
//
// Secrets: GROQ_API_KEY or GEMINI_API_KEY, and optionally EXTRACT_MODEL. The
// caller's own token is used for the database (RLS); no secret key is needed.

import { signedInClient } from "./auth.ts";
import { API_KEY_ENV, DEFAULT_EXTRACT_MODEL, extractDocument } from "./extract.ts";
import { handleExtract, type ScanDeps } from "./handler.ts";
import { supabaseStore } from "./store.ts";

const deps: ScanDeps = {
  authenticate: async (req) => supabaseStore(await signedInClient(req)),
  modelSpec: Deno.env.get("EXTRACT_MODEL") || DEFAULT_EXTRACT_MODEL,
  apiKeyFor: (provider) => Deno.env.get(API_KEY_ENV[provider]),
  extract: extractDocument,
  now: () => new Date(),
  log: (entry) => console.log(JSON.stringify(entry)),
};

export default { fetch: (req: Request) => handleExtract(req, deps) };
