// The rules of the extract-document Edge Function, without anything of Supabase
// or the network in it: index.ts connects those.
//
// Answers {extraction_id, draft, warnings}, or {code} with one of ErrorCode. The
// app turns the codes into Indonesian text.

import { maskAccount } from "./mask.ts";
import { normalizeDraft, referenceKey } from "./normalize.ts";
import {
  type BaseRequest,
  ExtractError,
  type ExtractResponse,
  type ModelSpec,
  parseModelSpec,
  type Provider,
  type TokenUsage,
} from "./provider.ts";
import { DOC_TYPE_HINTS, type DocTypeHint, type Draft } from "./schema.ts";
import { type ScanStore, StoreError } from "./store.ts";
import { type RecentTransaction, validateDraft } from "./validate.ts";

/** Successful reads per user per day (WIB). */
export const DAILY_LIMIT = 30;
export const MAX_IMAGE_BYTES = 4 * 1024 * 1024;
/** Room for the image in base64 (a third larger) and the other fields. */
export const MAX_BODY_BYTES = 6 * 1024 * 1024;

const MIME_TYPES = ["image/jpeg", "image/png", "image/webp"];
/** The app waits 60 s in all, so the AI gets far less time than in tools/eval. */
const AI_LIMITS = { timeoutMs: 20_000, maxRetries: 1, maxRetryWaitMs: 10_000 };

const STATUS = {
  UNAUTHORIZED: 401,
  BAD_REQUEST: 400,
  IMAGE_TOO_LARGE: 413,
  NO_WALLET: 403,
  NO_CATEGORY: 403,
  DAILY_LIMIT: 429,
  AI_BUSY: 503,
  AI_QUOTA: 503,
  AI_FAILED: 502,
  INTERNAL: 500,
} as const;
export type ErrorCode = keyof typeof STATUS;

/** All that is ever logged: never the image, the receipt, a key or an error message. */
export interface LogEntry {
  code: "OK" | ErrorCode;
  ms: number;
  tokens?: TokenUsage;
  /**
   * A short code, never a message: "auth_…", "ai_http_401", "ai_output", "db_42501", "config",
   * "unexpected". With "OK": why a check for a duplicate did not run.
   */
  cause?: string;
}

/** The caller is not known. `ours`: the server cannot check logins, so signing in again is useless. */
export class LoginError extends Error {
  constructor(readonly reason: string, readonly ours: boolean) {
    super(`Login error ${reason}`);
    this.name = "LoginError";
  }
}

export interface ScanDeps {
  /** Everything the signed-in caller may read and write. Throws LoginError. */
  authenticate(req: Request): Promise<ScanStore>;
  modelSpec: string;
  apiKeyFor(provider: Provider): string | undefined;
  extract(spec: ModelSpec, req: BaseRequest): Promise<ExtractResponse>;
  now(): Date;
  log(entry: LogEntry): void;
}

/** Ends the request with an error answer. */
class Refusal extends Error {
  constructor(readonly code: ErrorCode, readonly reason?: string) {
    super(code);
  }
}

export async function handleExtract(req: Request, deps: ScanDeps): Promise<Response> {
  const start = deps.now().getTime();
  let tokens: TokenUsage | undefined;
  const log = (code: LogEntry["code"], cause?: string) =>
    deps.log({
      code,
      ms: deps.now().getTime() - start,
      ...(tokens && { tokens }),
      ...(cause && { cause }),
    });

  try {
    const store = await deps.authenticate(req);
    const input = await readInput(req);
    await checkAllowed(store, deps.now());
    const { spec, apiKey } = readConfig(deps);

    const answer = await deps.extract(spec, { ...input, ...AI_LIMITS, apiKey });
    tokens = answer.usage;

    // From here on the full account number is gone: not stored, not sent, not logged.
    const draft = maskAccount(normalizeDraft(answer.raw));
    // Only for a warning: when a check fails, the user still gets what was read.
    let skipped: string | undefined;
    const orNothing = <T>(found: Promise<T[]>) =>
      found.catch((error): T[] => {
        skipped = toRefusal(error).reason;
        return [];
      });
    const [sameReferenceTotals, recentTransactions] = await Promise.all([
      orNothing(sameReferenceTotalsOf(store, draft)),
      orNothing(similarPayments(store, draft)),
    ]);
    const now = deps.now();
    const warnings = validateDraft(draft, { now, sameReferenceTotals, recentTransactions });
    const extraction_id = await store.saveExtraction({
      doc_type: draft.doc_type,
      model: deps.modelSpec,
      raw_json: draft,
      warnings,
    });
    log("OK", skipped);
    return Response.json({ extraction_id, draft, warnings });
  } catch (error) {
    const { code, reason } = toRefusal(error);
    log(code, reason);
    return Response.json({ code }, { status: STATUS[code] });
  }
}

type Input = Pick<BaseRequest, "imageBase64" | "mimeType" | "docTypeHint">;

async function readInput(req: Request): Promise<Input> {
  if (req.method !== "POST") throw new Refusal("BAD_REQUEST");
  if (Number(req.headers.get("content-length")) > MAX_BODY_BYTES) {
    throw new Refusal("IMAGE_TOO_LARGE");
  }
  const body = await req.json().catch(() => null);
  const imageBase64 = body?.image_base64;
  const mimeType = body?.mime_type;
  const docTypeHint = body?.doc_type_hint;
  if (
    typeof imageBase64 !== "string" || !isBase64(imageBase64) ||
    !MIME_TYPES.includes(mimeType) || !DOC_TYPE_HINTS.includes(docTypeHint as DocTypeHint)
  ) {
    throw new Refusal("BAD_REQUEST");
  }
  if (decodedLength(imageBase64) > MAX_IMAGE_BYTES) throw new Refusal("IMAGE_TOO_LARGE");
  return { imageBase64, mimeType, docTypeHint };
}

function isBase64(text: string): boolean {
  return text.length % 4 === 0 && /^[A-Za-z0-9+/]+={0,2}$/.test(text);
}

function decodedLength(base64: string): number {
  const padding = base64.endsWith("==") ? 2 : base64.endsWith("=") ? 1 : 0;
  return base64.length / 4 * 3 - padding;
}

/** The same conditions as the scan button in the app, plus the daily limit. */
async function checkAllowed(store: ScanStore, now: Date): Promise<void> {
  const [wallet, category, reads] = await Promise.all([
    store.hasActiveWallet(),
    store.hasActiveExpenseCategory(),
    store.countReadsSince(wibDayStart(now)),
  ]);
  if (!wallet) throw new Refusal("NO_WALLET");
  if (!category) throw new Refusal("NO_CATEGORY");
  if (reads >= DAILY_LIMIT) throw new Refusal("DAILY_LIMIT");
}

/** 00.00 in Jakarta (UTC+7, no summer time) of the day `now` falls in. */
export function wibDayStart(now: Date): Date {
  const offset = 7 * 60 * 60_000;
  const day = 24 * 60 * 60_000;
  return new Date(Math.floor((now.getTime() + offset) / day) * day - offset);
}

function readConfig(deps: ScanDeps): { spec: ModelSpec; apiKey: string } {
  let spec: ModelSpec;
  try {
    spec = parseModelSpec(deps.modelSpec);
  } catch {
    throw new Refusal("INTERNAL", "config");
  }
  const apiKey = deps.apiKeyFor(spec.provider);
  if (!apiKey) throw new Refusal("INTERNAL", "config");
  return { spec, apiKey };
}

/**
 * What was recorded earlier with the number of this proof. Not for receipts: shops start their
 * numbers again every day.
 */
function sameReferenceTotalsOf(store: ScanStore, draft: Draft): Promise<number[]> {
  const isProof = draft.doc_type === "bca_transfer" || draft.doc_type === "qris_payment";
  const key = isProof ? referenceKey(draft.reference_no) : null;
  return key === null ? Promise.resolve([]) : store.totalsWithReference(key);
}

/** Payments that may be this document, recorded earlier. */
function similarPayments(store: ScanStore, draft: Draft): Promise<RecentTransaction[]> {
  if (draft.occurred_at === null || draft.total === null) return Promise.resolve([]);
  return store.paymentsNear(new Date(draft.occurred_at), draft.total);
}

function toRefusal(error: unknown): Refusal {
  if (error instanceof Refusal) return error;
  if (error instanceof LoginError) {
    return new Refusal(error.ours ? "INTERNAL" : "UNAUTHORIZED", `auth_${error.reason}`);
  }
  if (error instanceof StoreError) return new Refusal("INTERNAL", `db_${error.code}`);
  if (!(error instanceof ExtractError)) return new Refusal("INTERNAL", "unexpected");

  const cause = error.kind === "http" ? `ai_http_${error.status}` : `ai_${error.kind}`;
  if (error.kind === "quota") return new Refusal("AI_QUOTA", cause);
  if (error.retryable) return new Refusal("AI_BUSY", cause);
  // A refused key or an unknown model: only we can repair that, trying again is useless.
  if (error.kind === "http" && [401, 403, 404].includes(error.status ?? 0)) {
    return new Refusal("INTERNAL", cause);
  }
  return new Refusal("AI_FAILED", cause);
}
