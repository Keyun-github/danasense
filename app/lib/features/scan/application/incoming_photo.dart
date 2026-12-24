import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/current_user.dart';

/// A shared photo on its way to the scan screen.
final incomingPhotoProvider = NotifierProvider<IncomingPhoto, Uint8List?>(
  IncomingPhoto.new,
);

class IncomingPhoto extends Notifier<Uint8List?> {
  @override
  Uint8List? build() {
    // Never for the next user.
    ref.watch(currentUserIdProvider);
    return null;
  }

  /// Takes the place of one that still waits.
  void offer(Uint8List photo) => state = photo;

  /// Gives the photo to the caller only.
  Uint8List? take() {
    final photo = state;
    state = null;
    return photo;
  }
}
