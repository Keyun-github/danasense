// Uses the built demo like a visitor, on a phone and a laptop, light and dark.
//   tools/demo/build.sh && NODE_PATH=$(npm root -g) node tools/demo/check.js <output folder>
// A word after the folder runs only the checks with that word, such as "hp light".
// Fails on a wrong result, an error in the browser, or a request to another
// address. The screenshots are for a person to look at.
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');
const { googleScript, ready, serve } = require('./demo_page.js');

const sizes = {
  hp: { width: 390, height: 844 },
  laptop: { width: 1280, height: 800 },
};
const timezoneId = 'Asia/Jakarta';

function check(condition, message) {
  if (!condition) throw new Error(message);
}

const button = (page, name) => page.getByRole('button', { name }).first();
const press = (page, name) => button(page, name).click();

/** What a screen reader finds. Some of it is text, the rest labels. */
const screenText = (page) =>
  page.evaluate(() =>
    [...document.querySelectorAll('flt-semantics')]
      .map((node) => node.getAttribute('aria-label') ?? (node.querySelector('flt-semantics') ? '' : node.innerText))
      .filter(Boolean)
      .join('\n'),
  );

/** The text on the screen once it matches [pattern]: its first group. */
async function read(page, pattern) {
  let text = '';
  for (let i = 0; i < 50; i++) {
    text = await screenText(page);
    const match = text.match(pattern);
    if (match) return match[1] ?? match[0];
    await page.waitForTimeout(100);
  }
  throw new Error(`${pattern} is not on the screen:\n${text.slice(0, 600)}`);
}

const rupiah = (text) => Number(text.replaceAll('.', ''));
const balance = async (page) => rupiah(await read(page, /Total saldo\s+Rp([\d.]+)/));
const spent = async (page) => rupiah(await read(page, /Pengeluaran bulan ini\s+Rp([\d.]+)/));

/** Waits for the new numbers on Beranda. */
const shows = (page, label, amount) =>
  read(page, new RegExp(`${label}\\s+Rp${amount.toLocaleString('id-ID').replaceAll('.', '\\.')}(?![\\d.])`));
const showsBalance = (page, amount) => shows(page, 'Total saldo', amount);
const showsSpent = (page, amount) => shows(page, 'Pengeluaran bulan ini', amount);

/** Beranda, and nothing on top of it. */
async function expectBeranda(page, after) {
  await read(page, /Total saldo/).catch((error) => {
    throw new Error(`${after}: not on Beranda. ${error.message}`);
  });
  check((await button(page, 'Batal').count()) === 0, `${after}: a sheet is still open`);
}

/** Chooses [name] in the menu or sheet that [opener] opens. */
async function choose(page, opener, name) {
  await press(page, opener);
  await page.getByText(name, { exact: true }).last().click();
}

async function addExpense(page) {
  await press(page, 'Tambah');
  const amount = page.getByLabel('Jumlah');
  await amount.click();
  // Flutter takes the keyboard a moment after the click; a person is slower.
  await page.waitForTimeout(300);
  await page.keyboard.type('45000', { delay: 30 });
  check((await amount.inputValue()) === '45.000', `typed ${await amount.inputValue()}`);
  await choose(page, 'Kategori', 'Jajan & kopi');
  await press(page, 'Simpan');
  await read(page, /Total saldo/);
}

/** One after another on the same page: each starts on Beranda and leaves it
 * there, without counting on what an earlier one added. */
const checks = {
  async splash(page, { load }) {
    let release;
    const held = new Promise((resolve) => (release = resolve));
    await page.route('**/main.dart.js', async (route) => {
      await held;
      await route.continue();
    });
    await page.clock.install();
    await load({ wait: false });
    const text = page.getByText('Memuat DanaSense…');
    const hint = page.getByText('Belum terbuka? Coba muat ulang halaman.');
    await text.waitFor();
    check(!(await hint.isVisible()), 'the hint shows too early');
    await page.clock.fastForward(21000);
    await hint.waitFor({ timeout: 5000 });
    await page.clock.resume();
    release();
    await ready(page);
    check((await page.locator('#splash').count()) === 0, 'the splash is still there');
  },

  async add(page) {
    const before = { spent: await spent(page), balance: await balance(page) };
    await addExpense(page);
    await showsSpent(page, before.spent + 45000);
    await showsBalance(page, before.balance - 45000);
  },

  async scan(page) {
    const before = await balance(page);
    const samples = [
      [/^Struk minimarket/, 'Kategori untuk semua barang', 'Belanja dapur'],
      [/^Bukti transfer BCA/, /^Kategori/, 'Jajan & kopi'],
      [/^Bukti QRIS/, /^Kategori/, 'Jajan & kopi'],
    ];
    for (const [sample, opener, category] of samples) {
      await press(page, 'Scan');
      await press(page, sample);
      await choose(page, opener, category);
      await press(page, 'Simpan');
      await read(page, /Total saldo/);
    }
    // 198.024, 275.000 with a fee of 2.500, and 35.000.
    await showsBalance(page, before - 510524);
    await press(page, 'Scan');
    await press(page, /^Bukti transfer BCA/);
    await read(page, /Bukti ini sudah tercatat\. Cek di Riwayat\./);
    await page.goBack();
    await expectBeranda(page, 'back from a recorded sample');
  },

  async csv(page) {
    const total = await spent(page);
    await press(page, 'Akun');
    const [download] = await Promise.all([
      page.waitForEvent('download'),
      page.getByText('Ekspor CSV', { exact: true }).click(),
    ]);
    const today = new Intl.DateTimeFormat('en-CA', { timeZone: timezoneId }).format();
    check(
      download.suggestedFilename() === `danasense-${today}.csv`,
      `the file is called ${download.suggestedFilename()}`,
    );
    const [header, ...rows] = fs
      .readFileSync(await download.path(), 'utf8')
      .replace(/^\uFEFF/, '')
      .trimEnd()
      .split(/\r?\n/)
      .map((line) => line.split(';'));
    const column = Object.fromEntries(header.map((name, index) => [name, index]));
    check(rows.length > 100, `only ${rows.length} rows`);
    check(rows.every((row) => row.length === header.length), 'a row has too few columns');
    const [year, month] = today.split('-');
    const inFile = rows
      .filter((row) => row[column['Jenis']] === 'Pengeluaran')
      .filter((row) => {
        const date = row[column['Tanggal']];
        return date.includes(year) && new RegExp(`[-/]${month}[-/]`).test(date);
      })
      .reduce((sum, row) => sum + Number(row[column['Jumlah']]), 0);
    check(inFile === total, `the file has ${inFile} for this month, Beranda ${total}`);
    await read(page, /transaksi disimpan\./);
  },

  async code(page, { context }) {
    const address = 'https://github.com/Keyun-github/danasense';
    await context.route('https://github.com/**', (route) => route.fulfill({ body: 'kode' }));
    const [tab] = await Promise.all([
      context.waitForEvent('page'),
      press(page, 'Lihat kode di GitHub'),
    ]);
    await tab.waitForURL(address);
    await expectBeranda(page, 'the link to the code');
  },

  async back(page) {
    await press(page, /^Pengeluaran bulan ini/);
    await button(page, 'Grafik').waitFor();
    await page.goBack();
    await expectBeranda(page, 'back from Laporan');

    await press(page, 'Tambah');
    await read(page, /Rincian/);
    await page.goBack();
    await expectBeranda(page, 'back from Tambah');

    await press(page, 'Scan');
    await press(page, /^Struk minimarket/);
    // It takes one second, which a busy computer can miss.
    await read(page, /Membuka hasil contoh…|Barang \(4\)/);
    await page.goBack();
    await expectBeranda(page, 'back while a sample opens');
    // The late reading must not come up afterwards.
    await page.waitForTimeout(1500);
    await expectBeranda(page, 'after the sample would have opened');

    await press(page, 'Scan');
    await press(page, /^Struk minimarket/);
    await press(page, 'Tambah barang');
    await page.getByLabel('Nama', { exact: true }).waitFor();
    await page.goBack();
    await expectBeranda(page, 'back from a sheet of Periksa');
  },

  async strip(page) {
    await press(page, 'Riwayat');
    const name = new Intl.DateTimeFormat('id-ID', { timeZone: timezoneId, month: 'long', year: 'numeric' }).format();
    const month = button(page, name);
    // The strip scrolls to the month by itself first.
    await month.waitFor();
    await page.waitForTimeout(600);
    const before = await month.boundingBox();
    const y = before.y + before.height / 2;
    const x = page.viewportSize().width / 2;
    await page.mouse.move(x, y);
    await page.mouse.down();
    await page.mouse.move(x + 60, y, { steps: 6 });
    await page.mouse.up();
    await page.waitForTimeout(600);
    const after = (await month.count()) === 0 ? null : await month.boundingBox();
    check(!after || Math.abs(after.x - before.x) > 20, `${name} did not move`);
    await press(page, 'Beranda');
    await expectBeranda(page, 'back from Riwayat');
  },

  async reload(page, { load }) {
    await press(page, 'Riwayat');
    await read(page, /Hari ini/);
    await load({ again: true });
    await expectBeranda(page, 'after the first reload');
    const before = await balance(page);
    await addExpense(page);
    await showsBalance(page, before - 45000);
    await press(page, 'Riwayat');
    await read(page, /Hari ini/);
    await load({ again: true });
    await expectBeranda(page, 'after a reload');
    await showsBalance(page, before);
  },
};

async function pictures(page, { shot }) {
  await shot('beranda');
  await press(page, /^Pengeluaran bulan ini/);
  await button(page, 'Grafik').waitFor();
  await shot('laporan-budget');
  await press(page, 'Grafik');
  await shot('laporan-grafik');
  await page.goBack();
  await press(page, 'Scan');
  await button(page, /^Bukti QRIS/).waitFor();
  await shot('contoh');
  await press(page, /^Struk minimarket/);
  await button(page, 'Kategori untuk semua barang').waitFor();
  await shot('periksa-struk');
}

async function main() {
  const [folder, only = ''] = process.argv.slice(2);
  check(folder, 'Usage: node tools/demo/check.js <output folder>');
  fs.mkdirSync(folder, { recursive: true });
  const started = Date.now();
  const site = await serve();
  const browser = await chromium.launch();
  const failures = [];
  let count = 0;

  /** One visitor: does [actions] on one page, and goes on after a failure. */
  async function visit(size, colorScheme, actions, scale) {
    const context = await browser.newContext({
      viewport: sizes[size],
      deviceScaleFactor: scale,
      colorScheme,
      timezoneId,
      locale: 'id-ID',
    });
    context.setDefaultTimeout(15000);
    const page = await context.newPage();
    let problems = [];
    page.on('pageerror', (error) => problems.push(`error: ${error.message}`));
    page.on('console', (message) => {
      if (message.type() === 'error' && !message.text().includes(googleScript)) {
        problems.push(`console: ${message.text()}`);
      }
    });
    page.on('request', (request) => {
      const url = request.url();
      if (!/^(blob|data):/.test(url) && !url.startsWith(site.url) && url !== googleScript) {
        problems.push(`request to ${url}`);
      }
    });
    const load = async ({ wait = true, again = false } = {}) => {
      // The splash check holds the app back, so the page is never "loaded".
      const options = { waitUntil: 'commit' };
      await (again ? page.reload(options) : page.goto(site.url, options));
      if (wait) await ready(page);
    };
    const shot = async (what) => {
      // Let animations and ripples finish.
      await page.waitForTimeout(700);
      await page.screenshot({ path: path.join(folder, `${size}-${colorScheme}-${what}.png`) });
    };
    for (const [name, action] of Object.entries(actions)) {
      const label = `${size} ${colorScheme} ${name}`;
      problems = [];
      count++;
      try {
        if (page.url() === 'about:blank' && name !== 'splash') await load();
        await action(page, { context, load, shot });
        check(problems.length === 0, 'errors in the browser');
      } catch (error) {
        failures.push(`${label}: ${[error.message, ...problems].join('\n')}`);
        await page
          .screenshot({ path: path.join(folder, `GAGAL-${label.replaceAll(' ', '-')}.png`) })
          .catch(() => {});
        await page.goto('about:blank');
      }
    }
    await context.close();
  }

  const visits = [];
  for (const actions of [checks, { pictures }]) {
    for (const size of Object.keys(sizes)) {
      for (const scheme of ['light', 'dark']) {
        const chosen = Object.fromEntries(
          Object.entries(actions).filter(([name]) => `${size} ${scheme} ${name}`.includes(only)),
        );
        if (Object.keys(chosen).length === 0) continue;
        visits.push(() => visit(size, scheme, chosen, actions === checks ? 1 : 2));
      }
    }
  }
  check(visits.length > 0, `No check is called "${only}"`);
  // More pages at once only make each of them slower.
  await Promise.all(
    Array.from({ length: 4 }, async () => {
      while (visits.length > 0) await visits.shift()();
    }),
  );
  await browser.close();
  site.close();

  for (const failure of failures) console.log(`GAGAL ${failure}\n`);
  const seconds = Math.round((Date.now() - started) / 1000);
  console.log(
    failures.length === 0
      ? `OK (${count} checks in ${seconds} s)`
      : `${failures.length} of ${count} checks failed (${seconds} s)`,
  );
  process.exitCode = failures.length === 0 ? 0 : 1;
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
