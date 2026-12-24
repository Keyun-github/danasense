import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/errors.dart';
import 'receipt_photo_source.dart';

const _longestSide = 1600;

/// On a long, narrow receipt the letters would become too small to read if the
/// longest side alone decided.
const _shortestSide = 800;

/// How long the shorter side of a [width] × [height] photo should become.
/// Pass it as both `minWidth` and `minHeight` of the compressor: that scales
/// both sides alike until the shorter one has this length, whichever way the
/// photo is turned.
int shrinkSide(int width, int height) {
  final short = math.min(width, height);
  final long = math.max(width, height);
  final fitting = short * _longestSide ~/ long;
  return math.min(short, math.max(_shortestSide, fitting));
}

/// The camera and gallery of the phone.
class DevicePhotoSource implements ReceiptPhotoSource {
  /// Every plugin call can be replaced in a test.
  DevicePhotoSource({
    bool? useDocumentScanner,
    this._scanDocument = _scanWithMlKit,
    this._pickImage = _pickWithPlugin,
    this._shrink = _shrinkWithPlugin,
    this._cacheFolders = _appCacheFolders,
  }) : _useDocumentScanner = useDocumentScanner ?? Platform.isAndroid;

  /// ML Kit's scanner cuts the receipt out and straightens it. Android only.
  final bool _useDocumentScanner;
  final Future<String?> Function() _scanDocument;
  final Future<String?> Function(ImageSource source) _pickImage;
  final Future<Uint8List> Function(String path) _shrink;
  final Future<List<Directory>> Function() _cacheFolders;

  @override
  Future<Uint8List?> take(PhotoOrigin origin) async {
    final path = await _photoPath(origin);
    if (path == null) return null;
    try {
      final small = await _shrink(path);
      if (small.isEmpty) throw const FormatException('empty image');
      return small;
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        const AppFailure('Foto tidak bisa dibaca. Coba foto lain.'),
        stackTrace,
      );
    } finally {
      await _deleteCopy(path);
    }
  }

  Future<String?> _photoPath(PhotoOrigin origin) async {
    if (origin == PhotoOrigin.camera && _useDocumentScanner) {
      try {
        return await _scanDocument();
      } on PlatformException catch (error) {
        if (error.message == 'Operation cancelled') return null;
      } on MissingPluginException {
        // Handled like a phone that cannot run the scanner.
      }
    }
    try {
      return await _pickImage(switch (origin) {
        PhotoOrigin.camera => ImageSource.camera,
        PhotoOrigin.gallery => ImageSource.gallery,
      });
    } on PlatformException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        AppFailure(switch (error.code) {
          'camera_access_denied' =>
            'DanaSense belum boleh memakai kamera. '
                'Izinkan di Pengaturan HP, atau pilih dari galeri.',
          'photo_access_denied' =>
            'DanaSense belum boleh membuka foto. Izinkan di Pengaturan HP.',
          _ => 'Kamera atau galeri tidak bisa dibuka. Coba lagi.',
        }, code: error.code),
        stackTrace,
      );
    }
  }

  /// Deletes [path] when it is a copy in the app's own cache. Never a photo in
  /// the user's gallery: links and `..` are resolved before comparing.
  Future<void> _deleteCopy(String path) async {
    try {
      final real = await File(path).resolveSymbolicLinks();
      for (final folder in await _cacheFolders()) {
        if (!folder.existsSync()) continue;
        final inside =
            '${await folder.resolveSymbolicLinks()}${Platform.pathSeparator}';
        if (real.startsWith(inside)) {
          await File(real).delete();
          return;
        }
      }
    } on FileSystemException {
      // The system empties the cache folder itself.
    }
  }
}

Future<String?> _scanWithMlKit() async {
  final scanner = DocumentScanner(
    options: DocumentScannerOptions(mode: ScannerMode.filter),
  );
  try {
    return (await scanner.scanDocument()).images?.firstOrNull;
  } finally {
    await scanner.close();
  }
}

Future<String?> _pickWithPlugin(ImageSource source) async {
  final photo = await ImagePicker().pickImage(
    source: source,
    requestFullMetadata: false,
  );
  return photo?.path;
}

/// Throws when [photo] is not an image.
Future<int> _shrinkSideOf(ui.ImmutableBuffer photo) async {
  final descriptor = await ui.ImageDescriptor.encoded(photo);
  final side = shrinkSide(descriptor.width, descriptor.height);
  descriptor.dispose();
  photo.dispose();
  return side;
}

/// [photo] as a small, upright JPEG without metadata. Throws, or gives nothing,
/// when it is not an image.
Future<Uint8List> shrinkPhotoBytes(Uint8List photo) async {
  final side = await _shrinkSideOf(
    await ui.ImmutableBuffer.fromUint8List(photo),
  );
  return FlutterImageCompress.compressWithList(
    photo,
    minWidth: side,
    minHeight: side,
    quality: 80,
  );
}

Future<Uint8List> _shrinkWithPlugin(String path) async {
  final side = await _shrinkSideOf(await ui.ImmutableBuffer.fromFilePath(path));
  // Turns the photo upright and drops its metadata by default.
  final small = await FlutterImageCompress.compressWithFile(
    path,
    minWidth: side,
    minHeight: side,
    quality: 80,
  );
  return small ?? Uint8List(0);
}

Future<List<Directory>> _appCacheFolders() async => [
  await getTemporaryDirectory(),
  Directory.systemTemp,
];
