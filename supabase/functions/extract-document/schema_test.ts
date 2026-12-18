import { assertEquals } from "@std/assert";
import { EXTRACTION_SCHEMA, STRICT_EXTRACTION_SCHEMA } from "./schema.ts";

type Node = Record<string, unknown>;

function objectNodes(node: unknown, found: Node[] = []): Node[] {
  if (Array.isArray(node)) {
    node.forEach((n) => objectNodes(n, found));
  } else if (node && typeof node === "object") {
    const n = node as Node;
    if (n.type === "object") found.push(n);
    Object.values(n).forEach((v) => objectNodes(v, found));
  }
  return found;
}

Deno.test("STRICT_EXTRACTION_SCHEMA closes every object and requires every property", () => {
  const nodes = objectNodes(STRICT_EXTRACTION_SCHEMA);
  assertEquals(nodes.length, 4); // root, items.items, transfer, field_confidence
  for (const node of nodes) {
    assertEquals(node.additionalProperties, false);
    const keys = Object.keys(node.properties as Node).sort();
    assertEquals([...(node.required as string[])].sort(), keys);
  }
});

Deno.test("EXTRACTION_SCHEMA sent to Gemini is unchanged", () => {
  assertEquals(JSON.stringify(EXTRACTION_SCHEMA).includes("additionalProperties"), false);
});
