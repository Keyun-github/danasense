import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/scan/data/receipt_photo_source.dart';

/// A real 1 × 1 image, so that it can be drawn.
final Uint8List testPhoto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

/// A [ReceiptPhotoSource] without a camera.
class FakePhotoSource implements ReceiptPhotoSource {
  /// What the user picks; null when they cancel.
  Uint8List? photo = testPhoto;

  final List<PhotoOrigin> asked = [];

  /// The next call throws this once.
  AppFailure? failNext;

  /// The camera stays open while this is set.
  Completer<void>? hold;

  @override
  Future<Uint8List?> take(PhotoOrigin origin) async {
    asked.add(origin);
    if (hold != null) await hold!.future;
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
    return photo;
  }
}
