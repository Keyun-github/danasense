import 'dart:io';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/scan/data/device_photo_source.dart';
import 'package:danasense/features/scan/data/receipt_photo_source.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  group('the size sent to the AI', () {
    test('the longest side becomes 1600', () {
      expect(shrinkSide(4000, 3000), 1200); // 1600 × 1200
      expect(shrinkSide(3000, 4000), 1200); // the same for a turned photo
    });
    test('a narrow receipt keeps 800 px', () {
      expect(shrinkSide(1500, 6000), 800); // 800 × 3200, not 400 × 1600
    });
    test('a small photo is not enlarged', () {
      expect(shrinkSide(700, 1200), 700);
      expect(shrinkSide(1200, 1600), 1200);
    });
  });

  final small = Uint8List.fromList([255, 216, 1]);
  late Directory root;
  late Directory cache;
  late List<String> asked;

  setUp(() {
    root = Directory.systemTemp.createTempSync('photo_source');
    addTearDown(() => root.deleteSync(recursive: true));
    cache = Directory('${root.path}/cache')..createSync();
    asked = [];
  });

  File photoIn(String folder) => File('${root.path}/$folder/photo.jpg')
    ..createSync(recursive: true)
    ..writeAsBytesSync([1, 2, 3]);

  DevicePhotoSource source({
    bool scanner = true,
    Future<String?> Function()? scan,
    Future<String?> Function(ImageSource source)? pick,
    Future<Uint8List> Function(String path)? shrink,
  }) => DevicePhotoSource(
    useDocumentScanner: scanner,
    scanDocument: () {
      asked.add('scanner');
      return scan == null ? Future.value('/scanned.jpg') : scan();
    },
    pickImage: (from) {
      asked.add(from.name);
      return pick == null ? Future.value('/picked.jpg') : pick(from);
    },
    shrink: (path) {
      asked.add('shrink $path');
      return shrink == null ? Future.value(small) : shrink(path);
    },
    cacheFolders: () async => [cache, Directory('${root.path}/missing')],
  );

  Matcher failsWith(String message) => throwsA(
    isA<AppFailure>().having((failure) => failure.message, 'message', message),
  );

  group('where the photo comes from', () {
    test('the camera on Android: the document scanner', () async {
      expect(await source().take(PhotoOrigin.camera), small);
      expect(asked, ['scanner', 'shrink /scanned.jpg']);
    });

    test('the camera on iOS: the plain camera', () async {
      await source(scanner: false).take(PhotoOrigin.camera);
      expect(asked, ['camera', 'shrink /picked.jpg']);
    });

    test('the gallery never uses the scanner', () async {
      await source().take(PhotoOrigin.gallery);
      expect(asked, ['gallery', 'shrink /picked.jpg']);
    });

    test('a cancelled scanner does not open the camera', () async {
      final photo = await source(
        scan: () => throw PlatformException(
          code: 'DocumentScanner',
          message: 'Operation cancelled',
        ),
      ).take(PhotoOrigin.camera);
      expect(photo, isNull);
      expect(asked, ['scanner']);
    });

    test('a phone without the scanner uses the plain camera', () async {
      for (final error in <Object>[
        PlatformException(
          code: 'DocumentScanner',
          message: 'Failed to start document scanner',
        ),
        MissingPluginException(),
      ]) {
        asked.clear();
        final photo = await source(scan: () => throw error)
            .take(PhotoOrigin.camera);
        expect(photo, small);
        expect(asked, ['scanner', 'camera', 'shrink /picked.jpg']);
      }
    });

    test('nothing picked', () async {
      final photo = await source(pick: (_) async => null)
          .take(PhotoOrigin.gallery);
      expect(photo, isNull);
      expect(asked, ['gallery']);
    });
  });

  group('the copy the camera or gallery made', () {
    Future<void> take(String path) =>
        source(pick: (_) async => path).take(PhotoOrigin.gallery);

    test('is deleted from the cache folder', () async {
      final photo = photoIn('cache/sub');
      await take(photo.path);
      expect(photo.existsSync(), isFalse);
    });

    test('is deleted when shrinking fails too', () async {
      final photo = photoIn('cache');
      await expectLater(
        source(
          pick: (_) async => photo.path,
          shrink: (_) async => throw const FormatException(),
        ).take(PhotoOrigin.gallery),
        throwsA(isA<AppFailure>()),
      );
      expect(photo.existsSync(), isFalse);
    });

    test('a file outside the cache folder is never deleted', () async {
      final gallery = photoIn('gallery');
      await take(gallery.path);
      final neighbour = photoIn('cache-other');
      await take(neighbour.path);
      final dotted = photoIn('.');
      await take('${cache.path}/../photo.jpg');
      final link = Link('${cache.path}/link.jpg')..createSync(gallery.path);
      await take(link.path);
      for (final file in [gallery, neighbour, dotted]) {
        expect(file.existsSync(), isTrue, reason: file.path);
      }
    });
  });

  group('what the user reads', () {
    test('a photo that cannot be shrunk', () async {
      for (final shrink in <Future<Uint8List> Function(String)>[
        (_) async => Uint8List(0),
        (_) async => throw PlatformException(code: 'x'),
      ]) {
        await expectLater(
          source(shrink: shrink).take(PhotoOrigin.gallery),
          failsWith('Foto tidak bisa dibaca. Coba foto lain.'),
        );
      }
    });

    test('a camera or gallery that does not open', () async {
      for (final (code, message) in [
        (
          'camera_access_denied',
          'DanaSense belum boleh memakai kamera. '
              'Izinkan di Pengaturan HP, atau pilih dari galeri.',
        ),
        (
          'photo_access_denied',
          'DanaSense belum boleh membuka foto. Izinkan di Pengaturan HP.',
        ),
        (
          'no_available_camera',
          'Kamera atau galeri tidak bisa dibuka. Coba lagi.',
        ),
      ]) {
        await expectLater(
          source(
            scanner: false,
            pick: (_) async => throw PlatformException(code: code),
          ).take(PhotoOrigin.camera),
          failsWith(message),
        );
      }
    });
  });
}
