// Serves app/build/web like GitHub Pages does, and opens it in a browser. Shared
// by check.js and images.js.
const fs = require('fs');
const http = require('http');
const path = require('path');

const root = path.join(__dirname, '../../app/build/web');
const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.ttf': 'font/ttf',
  '.wasm': 'application/wasm',
};

/** The only outside address the page asks for: a leftover of the sign-in
 * package. The page's own rules block it. */
const googleScript = 'https://accounts.google.com/gsi/client';

/** Serves the built demo under /danasense/. */
async function serve() {
  if (!fs.existsSync(path.join(root, 'index.html'))) {
    throw new Error('Run tools/demo/build.sh first');
  }
  const server = http.createServer((request, response) => {
    const { pathname } = new URL(request.url, 'http://localhost');
    const inside = pathname.startsWith('/danasense/')
      ? decodeURIComponent(pathname.slice('/danasense/'.length)) || 'index.html'
      : null;
    const file = inside === null ? null : path.join(root, inside);
    if (!file?.startsWith(root + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
      response.writeHead(404).end();
      return;
    }
    response.writeHead(200, {
      'Content-Type': types[path.extname(file)] ?? 'application/octet-stream',
    });
    fs.createReadStream(file).pipe(response);
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  return {
    url: `http://127.0.0.1:${server.address().port}/danasense/`,
    close: () => {
      server.closeAllConnections();
      server.close();
    },
  };
}

/** Waits until the app is drawn, then makes its buttons findable by role. */
async function ready(page) {
  await page.locator('#splash').waitFor({ state: 'detached', timeout: 60000 });
  await page.locator('flt-semantics-placeholder').dispatchEvent('click');
  await page.getByRole('button', { name: 'Scan' }).first().waitFor();
}

module.exports = { googleScript, ready, serve };
