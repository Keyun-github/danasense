import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';

enum PhotoOrigin { camera, gallery }

/// Takes or picks the photo of a receipt. Throws [AppFailure] only.
abstract class ReceiptPhotoSource {
  /// A JPEG that is upright, small, and without metadata such as the location.
  /// It exists in memory only. Null when the user cancels.
  Future<Uint8List?> take(PhotoOrigin origin);
}

final receiptPhotoSourceProvider = Provider<ReceiptPhotoSource>(
  (ref) =>
      throw UnimplementedError('Override receiptPhotoSourceProvider in main()'),
);
