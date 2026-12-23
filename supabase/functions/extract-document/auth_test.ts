import { assertEquals, assertRejects } from "@std/assert";
import { exportJWK, generateKeyPair, SignJWT } from "npm:jose@6.3.1";
import { signedInClient } from "./auth.ts";
import { LoginError } from "./handler.ts";

const { publicKey, privateKey } = await generateKeyPair("ES256");
const ENV = {
  url: "http://supabase.test",
  publishableKeys: { default: "pk" },
  secretKeys: {},
  jwks: { keys: [{ ...(await exportJWK(publicKey)), kid: "k1", alg: "ES256", use: "sig" }] },
};

function token(key: CryptoKey | Uint8Array, alg: string, expires: string) {
  return new SignJWT({ role: "authenticated" })
    .setProtectedHeader({ alg, kid: "k1" })
    .setSubject("aaaaaaaa-0000-0000-0000-000000000001")
    .setAudience("authenticated").setIssuedAt().setExpirationTime(expires).sign(key);
}

function call(bearer: string | null, env: Partial<typeof ENV> = ENV) {
  const headers = bearer === null ? undefined : { authorization: `Bearer ${bearer}` };
  return signedInClient(new Request("http://localhost", { method: "POST", headers }), env);
}

const valid = await token(privateKey, "ES256", "1h");

Deno.test("a signed-in user gets a client", async () => {
  assertEquals(typeof (await call(valid)).from, "function");
});

const legacy = await token(new TextEncoder().encode("x".repeat(32)), "HS256", "1h");
for (
  const [name, bearer] of [
    ["no token", null],
    ["not a token", "abc"],
    ["an expired token", await token(privateKey, "ES256", "-1h")],
    ["a token signed with a shared secret", legacy],
    [
      "a token of another project",
      await token((await generateKeyPair("ES256")).privateKey, "ES256", "1h"),
    ],
  ] as const
) {
  Deno.test(`${name}: the user must sign in again`, async () => {
    const error = await assertRejects(() => call(bearer), LoginError);
    assertEquals(error.ours, false);
    assertEquals(/^\w+$/.test(error.reason), true, error.reason);
  });
}

Deno.test("no project URL or no publishable key: our fault, not the user's", async () => {
  for (const env of [{ ...ENV, url: "" }, { ...ENV, publishableKeys: {} }]) {
    // deno-lint-ignore no-explicit-any
    const error = await assertRejects(() => call(valid, env as any), LoginError);
    assertEquals(error.ours, true, error.reason);
  }
});
