import { assert, assertEquals, assertStringIncludes } from "@std/assert";

const PASSWORD = "Kata-sandi_uji.123";

interface Result {
  code: number;
  out: string;
  err: string;
}

/** Runs the script in [folder] with these lines typed. Never touches the real key folder. */
async function makeKey(folder: string, typed: string[], env = {}): Promise<Result> {
  const child = new Deno.Command("bash", {
    args: ["tools/release/make-key.sh"],
    env: { DANASENSE_KEY_DIR: folder, LANG: "en_US.UTF-8", LC_ALL: "en_US.UTF-8", ...env },
    stdin: "piped",
    stdout: "piped",
    stderr: "piped",
  }).spawn();
  const writer = child.stdin.getWriter();
  // The script may stop before it has read everything.
  await writer.write(new TextEncoder().encode(typed.map((line) => `${line}\n`).join("")))
    .catch(() => {});
  await writer.close().catch(() => {});
  const { code, stdout, stderr } = await child.output();
  return { code, out: new TextDecoder().decode(stdout), err: new TextDecoder().decode(stderr) };
}

/** What `keytool` itself says about the key, opened with the values Gradle reads. */
async function inspect(folder: string): Promise<string> {
  const values = Object.fromEntries(
    (await Deno.readTextFile(`${folder}/key.properties`)).trim().split("\n")
      .map((line) => line.split("=") as [string, string]),
  );
  assertEquals(values.keyPassword, values.storePassword);
  const { code, stdout } = await new Deno.Command("keytool", {
    args: [
      ...["-list", "-v", "-keystore", `${folder}/${values.storeFile}`],
      ...["-storepass:env", "KEY_PASSWORD", "-alias", values.keyAlias],
    ],
    env: { KEY_PASSWORD: values.storePassword },
  }).output();
  assertEquals(code, 0);
  return new TextDecoder().decode(stdout);
}

async function inNewFolder(run: (folder: string) => Promise<void>) {
  const parent = await Deno.makeTempDir();
  try {
    await run(`${parent}/kunci`);
  } finally {
    await Deno.remove(parent, { recursive: true });
  }
}

function filesIn(folder: string): string[] {
  try {
    return [...Deno.readDirSync(folder)].map((entry) => entry.name).sort();
  } catch {
    return [];
  }
}

Deno.test("make-key makes a key that opens with the password", () =>
  inNewFolder(async (folder) => {
    const { code } = await makeKey(folder, [PASSWORD, PASSWORD]);
    assertEquals(code, 0);

    const properties = await Deno.readTextFile(`${folder}/key.properties`);
    assertStringIncludes(properties, `storePassword=${PASSWORD}\n`);
    const key = await inspect(folder);
    assertStringIncludes(key, "danasense");
    assertStringIncludes(key, "Owner: CN=DanaSense\n");
    const until = new Date(key.match(/until: (.+)/)![1].replace(/ [A-Z]{3,4} (\d{4})$/, " $1"));
    assert(until.getFullYear() >= new Date().getFullYear() + 26, `valid until ${until}`);
  }));

Deno.test("make-key prints the SHA-1 and never the password", () =>
  inNewFolder(async (folder) => {
    const { out, err } = await makeKey(folder, [PASSWORD, PASSWORD]);
    const sha1 = (await inspect(folder)).match(/SHA1: ([0-9A-F:]{59})/)![1];
    assertStringIncludes(out, sha1);
    assertStringIncludes(out, "com.danasense.app");
    assert(!out.includes(PASSWORD) && !err.includes(PASSWORD));
  }));

Deno.test("make-key lets only the owner read the key", () =>
  inNewFolder(async (folder) => {
    await makeKey(folder, [PASSWORD, PASSWORD]);
    const mode = async (path: string) => (await Deno.stat(path)).mode! & 0o777;
    assertEquals(await mode(folder), 0o700);
    assertEquals(await mode(`${folder}/release.jks`), 0o600);
    assertEquals(await mode(`${folder}/key.properties`), 0o600);
  }));

for (const existing of [["release.jks"], ["key.properties"], ["key.properties", "release.jks"]]) {
  Deno.test(`make-key refuses to replace a key: ${existing.join(", ")}`, () =>
    inNewFolder(async (folder) => {
      await Deno.mkdir(folder);
      for (const name of existing) await Deno.writeTextFile(`${folder}/${name}`, "asli");

      const { code, err } = await makeKey(folder, [PASSWORD, PASSWORD]);

      assertEquals(code, 1);
      assertStringIncludes(err, `Kunci sudah ada di ${folder}. Tidak ada yang diubah.`);
      assertEquals(filesIn(folder), existing);
      for (const name of existing) {
        assertEquals(await Deno.readTextFile(`${folder}/${name}`), "asli");
      }
    }));
}

Deno.test("make-key makes nothing when the two passwords differ", () =>
  inNewFolder(async (folder) => {
    const { code, err } = await makeKey(folder, [PASSWORD, `${PASSWORD}4`]);
    assertEquals(code, 1);
    assertStringIncludes(err, "Kata sandi tidak sama. Tidak ada yang dibuat.");
    assertEquals(filesIn(folder), []);
  }));

for (
  const bad of ["", "pendek1", "dua belas karakter", "kata#sandi=panjang", "kata-sandi-é-panjang"]
) {
  Deno.test(`make-key refuses the password "${bad}"`, () =>
    inNewFolder(async (folder) => {
      const { code, err } = await makeKey(folder, [bad, bad]);
      assertEquals(code, 1);
      assertStringIncludes(err, "Pakai minimal 12 karakter: huruf, angka, - _ atau titik.");
      assertEquals(filesIn(folder), []);
    }));
}

Deno.test("make-key leaves nothing half-made when keytool fails", () =>
  inNewFolder(async (folder) => {
    const tools = await Deno.makeTempDir();
    try {
      // Writes a broken key first, like a full disk would.
      await Deno.writeTextFile(
        `${tools}/keytool`,
        `#!/bin/bash\necho rusak > "$DANASENSE_KEY_DIR/release.jks"\necho "keytool error: penuh"\nexit 1\n`,
        { mode: 0o700 },
      );
      const { code, err } = await makeKey(folder, [PASSWORD, PASSWORD], {
        PATH: `${tools}:/usr/bin:/bin`,
      });
      assertEquals(code, 1);
      assertStringIncludes(err, "keytool error: penuh");
      assertEquals(filesIn(folder), []);
    } finally {
      await Deno.remove(tools, { recursive: true });
    }
  }));
