// Draws the page's icon and the picture of a shared link into app/web.
//   tools/demo/build.sh && NODE_PATH=$(npm root -g) node tools/demo/images.js
// Only needed again when the icon or Beranda changes. The icon comes from the
// Android app and the phone shows the real demo, so neither can drift.
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');
const { ready, serve } = require('./demo_page.js');

const app = path.join(__dirname, '../../app');
const read = (file) => fs.readFileSync(path.join(app, file));

const wallet = [
  ...read('android/app/src/main/res/drawable/ic_launcher_foreground.xml')
    .toString()
    .matchAll(/fillColor="([^"]+)"\s+android:pathData="([^"]+)"/g),
]
  .map(([, color, d]) => `<path fill="${color}" d="${d}"/>`)
  .join('');

/** The launcher icon as it looks on a phone: the middle 72 units on black. */
const icon = (size) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="18 18 72 72" width="${size}" height="${size}"
    style="display:block;background:#000;border-radius:${Math.round(size * 0.23)}px">${wallet}</svg>`;

async function main() {
  const browser = await chromium.launch();
  const site = await serve();

  const phone = await browser.newPage({
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 2,
    colorScheme: 'light',
    timezoneId: 'Asia/Jakarta',
  });
  await phone.goto(site.url);
  await ready(phone);
  await phone.waitForTimeout(700);
  const beranda = (await phone.screenshot()).toString('base64');
  site.close();

  const page = await browser.newPage();
  await page.setViewportSize({ width: 64, height: 64 });
  await page.setContent(`<body style="margin:0">${icon(64)}`);
  await page.screenshot({ path: path.join(app, 'web/favicon.png'), omitBackground: true });

  const font = (weight, file) =>
    `@font-face{font-family:Jakarta;font-weight:${weight};src:url(data:font/ttf;base64,${read(
      `assets/fonts/plus_jakarta_sans/PlusJakartaSans-${file}.ttf`,
    ).toString('base64')})}`;
  await page.setViewportSize({ width: 1200, height: 630 });
  await page.setContent(`<style>
      ${font(500, 'Medium')}${font(800, 'ExtraBold')}
      body { margin: 0; height: 630px; overflow: hidden; position: relative; background: #F2F2F4; font-family: Jakarta; }
      .text { position: absolute; left: 88px; top: 0; bottom: 0; width: 540px; display: flex; flex-direction: column; justify-content: center; }
      h1 { margin: 32px 0 14px; font-size: 76px; font-weight: 800; letter-spacing: -2.5px; line-height: 1; color: #1C1C1E; }
      p { margin: 0; text-wrap: balance; font-size: 30px; font-weight: 500; line-height: 1.4; color: #66666B; }
      .phone { position: absolute; right: 96px; top: 64px; width: 372px; border-radius: 48px; border: 10px solid #1C1C1E; box-shadow: 0 24px 60px rgba(0, 0, 0, .18); }
    </style>
    <div class="text">${icon(112)}<h1>DanaSense</h1><p>Catat pengeluaran, scan struk, atur budget.</p></div>
    <img class="phone" src="data:image/png;base64,${beranda}">`);
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: path.join(app, 'web/og.png') });
  await browser.close();
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
