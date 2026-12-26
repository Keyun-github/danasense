import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../core/errors.dart';
import '../features/export/data/file_saver.dart';

// Only for `main_demo.dart`: `package:web` does not compile outside a browser,
// and so not in the tests either.

/// The browser downloads the file.
class BrowserFileSaver implements FileSaver {
  const BrowserFileSaver();

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    try {
      final url = web.URL.createObjectURL(
        web.Blob(
          [bytes.toJS].toJS,
          web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
        ),
      );
      (web.document.createElement('a') as web.HTMLAnchorElement)
        ..href = url
        ..download = name
        ..click();
      // The download has its own hold on the data once it has started.
      Future<void>.delayed(
        const Duration(minutes: 1),
        () => web.URL.revokeObjectURL(url),
      );
      return true;
    } catch (_) {
      throw const AppFailure('CSV gagal disimpan. Coba lagi.');
    }
  }
}

void openSourcePage() => web.window.open(
  'https://github.com/Keyun-github/danasense',
  '_blank',
  'noopener',
);
