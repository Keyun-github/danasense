import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The page around the web demo. `tools/demo/check.js` tries it in a browser.
void main() {
  late String page;

  setUpAll(() => page = File('web/index.html').readAsStringSync());

  test('has what Flutter, the reader and a shared link need', () {
    for (final text in [
      r'<base href="$FLUTTER_BASE_HREF">',
      'lang="id"',
      '<title>DanaSense</title>',
      'Memuat DanaSense…',
      'Belum terbuka? Coba muat ulang halaman.',
      'property="og:title"',
      'property="og:description"',
      'property="og:image" '
          'content="https://keyun-github.github.io/danasense/og.png"',
    ]) {
      expect(page, contains(text));
    }
  });

  test('may load nothing from elsewhere and send nothing away', () {
    final lock = RegExp(
      r'http-equiv="Content-Security-Policy"\s+content="([^"]+)"',
    ).firstMatch(page)![1]!;
    expect(
      lock.replaceAll(RegExp(r'\s+'), ' ').trim(),
      "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; "
      "style-src 'self' 'unsafe-inline'; img-src 'self' blob: data:; "
      "font-src 'self' data:; connect-src 'self' data: blob:; "
      "worker-src 'self' blob:; base-uri 'self'; form-action 'none'",
    );
  });

  test('has its pictures', () {
    for (final name in ['favicon.png', 'og.png']) {
      expect(File('web/$name').lengthSync(), greaterThan(100), reason: name);
    }
  });
}
