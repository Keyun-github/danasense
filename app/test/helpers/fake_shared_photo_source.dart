import 'dart:async';
import 'dart:typed_data';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/scan/data/shared_photo_source.dart';

import 'fake_photo_source.dart';

/// A [SharedPhotoSource] that a test shares photos with.
class FakeSharedPhotoSource implements SharedPhotoSource {
  final _photos = StreamController<Uint8List>();

  @override
  Stream<Uint8List> get photos => _photos.stream;

  void share([Uint8List? photo]) => _photos.add(photo ?? testPhoto);

  void fail(String message) => _photos.addError(AppFailure(message));
}
