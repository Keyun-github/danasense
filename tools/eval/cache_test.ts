import { assertEquals, assertNotEquals } from "@std/assert";
import { parseModelSpec } from "../../supabase/functions/extract-document/provider.ts";
import { type CachedCall, cacheKey, readCache, writeCache } from "./cache.ts";

const image = new Uint8Array([1, 2, 3]);
const flashLite = parseModelSpec("gemini-3.5-flash-lite:minimal");

Deno.test("cacheKey changes with image, model, level, hint and prompt", async () => {
  const base = await cacheKey(image, flashLite, "auto");
  assertEquals(await cacheKey(image, flashLite, "auto"), base);

  const variants = [
    await cacheKey(new Uint8Array([1, 2, 4]), flashLite, "auto"),
    await cacheKey(image, parseModelSpec("gemini-helium:minimal"), "auto"),
    await cacheKey(image, parseModelSpec("gemini-3.5-flash-lite:low"), "auto"),
    await cacheKey(image, flashLite, "receipt"),
    await cacheKey(image, flashLite, "auto", "a different prompt"),
  ];
  for (const key of variants) assertNotEquals(key, base);
  assertEquals(new Set(variants).size, variants.length);
});

Deno.test("readCache/writeCache round trip", async () => {
  const dir = await Deno.makeTempDir();
  try {
    const value: CachedCall = {
      raw: { total: 25000 },
      error: null,
      usage: { input: 1, output: 2, thought: 0, cached: 0 },
      latencyMs: 1200,
      createdAt: "2026-12-18T12:00:00.000Z",
    };
    await writeCache(`${dir}/cache`, "k1", value);
    assertEquals(await readCache(`${dir}/cache`, "k1"), value);
    const names = [...Deno.readDirSync(`${dir}/cache`)].map((e) => e.name);
    assertEquals(names, ["k1.json"]); // no leftover .tmp file
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
});

Deno.test("readCache: missing or corrupt file is a miss", async () => {
  const dir = await Deno.makeTempDir();
  try {
    assertEquals(await readCache(dir, "nope"), null);
    assertEquals(await readCache(`${dir}/missing-dir`, "nope"), null);
    await Deno.writeTextFile(`${dir}/half.json`, "{ half");
    assertEquals(await readCache(dir, "half"), null);
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
});
