import { assertEquals } from "@std/assert";
import { loadDataset } from "./run_eval.ts";

const valid = (verified: boolean) =>
  JSON.stringify({
    doc_type: "qris_payment",
    merchant_or_party: "Warung",
    occurred_at: "2026-12-18T12:00",
    total: 25000,
    reference_no: "QR1",
    items: [],
    verified,
  });

Deno.test("loadDataset pairs images with ground truth and reports problems", async () => {
  const dir = await Deno.makeTempDir();
  try {
    await Deno.writeFile(`${dir}/a.jpg`, new Uint8Array([1]));
    await Deno.writeTextFile(`${dir}/a.json`, valid(true));
    await Deno.writeFile(`${dir}/b.PNG`, new Uint8Array([1]));
    await Deno.writeTextFile(`${dir}/b.json`, valid(false));
    await Deno.writeFile(`${dir}/c.jpeg`, new Uint8Array([1])); // no ground truth
    await Deno.writeFile(`${dir}/d.jpg`, new Uint8Array([1]));
    await Deno.writeTextFile(`${dir}/d.json`, "{ broken");
    await Deno.writeTextFile(`${dir}/e.json`, valid(true)); // no image
    await Deno.writeTextFile(`${dir}/.DS_Store`, "");

    const strict = await loadDataset(dir, false);
    assertEquals(strict.entries.map((e) => [e.id, e.mimeType]), [["a", "image/jpeg"]]);
    assertEquals(strict.skippedUnverified, 1);
    assertEquals(strict.problems.length, 3);
    assertEquals(strict.problems[0], "c: belum ada ground truth (c.json)");

    const loose = await loadDataset(dir, true);
    assertEquals(loose.entries.map((e) => [e.id, e.mimeType]), [["a", "image/jpeg"], [
      "b",
      "image/png",
    ]]);
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
});
