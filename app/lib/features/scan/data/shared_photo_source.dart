import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import 'device_photo_source.dart';

/// Photos that another app sends to DanaSense.
abstract class SharedPhotoSource {
  /// Small, upright JPEGs in memory, also the one the app was opened with. A
  /// photo that cannot be used is an [AppFailure] on this stream, which goes on
  /// after it. For one listener.
  Stream<Uint8List> get photos;
}

/// Overridden with the real implementation in main().
final sharedPhotoSourceProvider = Provider<SharedPhotoSource>(
  (ref) => throw UnimplementedError('sharedPhotoSourceProvider'),
);

/// The Android share menu. `MainActivity` keeps the newest shared photo until
/// `take` asks for it, and calls `arrived` for one that comes in later.
class ChannelSharedPhotoSource implements SharedPhotoSource {
  /// [shrink] and [timeout] can be replaced in a test.
  ChannelSharedPhotoSource({
    this._channel = const MethodChannel('com.danasense.app/share'),
    this._shrink = shrinkPhotoBytes,
    this._timeout = const Duration(seconds: 15),
  });

  final MethodChannel _channel;
  final Future<Uint8List> Function(Uint8List photo) _shrink;

  /// Another app hands over the photo, so it may never come.
  final Duration _timeout;

  late final _photos = StreamController<Uint8List>(
    onListen: () {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'arrived') unawaited(_take());
      });
      unawaited(_take());
    },
    onCancel: () => _channel.setMethodCallHandler(null),
  );

  /// Requests are numbered, so a slow photo cannot replace a newer one.
  int _requests = 0;
  int _newestPhoto = 0;

  @override
  Stream<Uint8List> get photos => _photos.stream;

  Future<void> _take() async {
    final request = ++_requests;
    try {
      final photo = await _channel
          .invokeMethod<Uint8List>('take')
          .timeout(_timeout);
      // Nothing waited: an earlier request got the photo already.
      if (photo == null) return;
      _newestPhoto = math.max(_newestPhoto, request);
      final small = await _shrink(photo);
      if (small.isEmpty) throw const FormatException('empty image');
      if (request == _newestPhoto) _photos.add(small);
    } on MissingPluginException {
      // A phone without the bridge shares nothing.
    } catch (_, stackTrace) {
      if (request < _newestPhoto) return;
      _photos.addError(
        const AppFailure('Foto tidak bisa dibaca. Coba foto lain.'),
        stackTrace,
      );
    }
  }
}
