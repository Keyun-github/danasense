// Who is calling: checks the session token and gives a database client that
// acts as that user (RLS). No secret key is involved.

import {
  createContextClient,
  verifyAuth,
  type VerifyAuthOptions,
} from "npm:@supabase/server@1.10.0/core";
import type { SupabaseClient } from "npm:@supabase/supabase-js@2.121.0";
import { LoginError } from "./handler.ts";

/** Throws LoginError. `env` replaces the platform's variables in tests. */
export async function signedInClient(
  req: Request,
  env?: VerifyAuthOptions["env"],
): Promise<SupabaseClient> {
  const { data, error } = await verifyAuth(req, { auth: "user", env });
  if (error) throw new LoginError(error.code, error.status >= 500);
  try {
    return createContextClient({ auth: { token: data.token }, env });
  } catch (error) {
    throw new LoginError((error as { code?: string }).code ?? "unknown", true);
  }
}
