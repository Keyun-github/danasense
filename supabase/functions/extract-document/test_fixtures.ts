// Shared test data (not a test file: no Deno.test here, so importing it
// from several *_test.ts files does not register tests twice).

// Real-looking 429 bodies. Per-minute limits must keep retrying; per-day limits must stop.
export const GEMINI_PER_MINUTE_BODY =
  '{"error":{"message":"Rate limit exceeded (limit: 5 requests per minute on Free Tier). Please retry in 14s or upgrade.","details":[{"violations":[{"quotaId":"GenerateRequestsPerMinutePerProjectPerModel-FreeTier"}]}]}}';
export const GEMINI_PER_DAY_BODY =
  '{"error":{"message":"Quota exceeded for metric: generate_content_free_tier_requests, limit: 20. Please retry in 41m3s.","details":[{"violations":[{"quotaId":"GenerateRequestsPerDayPerProjectPerModel-FreeTier"}]}]}}';
export const GROQ_PER_DAY_BODY =
  "Rate limit reached for model `qwen/qwen3.8-27b` on requests per day (RPD): Limit 100, Used 100, Requested 1. Please try again in 14m24s.";
export const GROQ_PER_MINUTE_BODY =
  "Rate limit reached for model `qwen/qwen3.8-27b` on tokens per minute (TPM): Limit 8000, Used 6500, Requested 4100. Please try again in 19.5s.";
