import 'dart:async';
import 'dart:typed_data';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/export/data/file_saver.dart';

/// A [FileSaver] without a phone.
class FakeFileSaver implements FileSaver {
  final List<({String name, Uint8List bytes})> saved = [];

  /// False: the user goes back from the "save as" screen.
  bool picksPlace = true;

  /// The next call throws this once.
  AppFailure? failNext;

  /// The "save as" screen stays open while this is set.
  Completer<void>? hold;

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    if (hold != null) await hold!.future;
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
    if (picksPlace) saved.add((name: name, bytes: bytes));
    return picksPlace;
  }
}
