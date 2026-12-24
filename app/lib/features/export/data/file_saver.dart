import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';

abstract class FileSaver {
  /// Lets the user pick a place for a CSV file and writes it there. False when
  /// they pick none. Throws [AppFailure] only.
  Future<bool> save(String name, Uint8List bytes);
}

/// Overridden with the real implementation in main().
final fileSaverProvider = Provider<FileSaver>(
  (ref) => throw UnimplementedError('fileSaverProvider'),
);

/// The "save as" screen of Android, through `CsvSaver.kt`.
class ChannelFileSaver implements FileSaver {
  const ChannelFileSaver();

  static const _channel = MethodChannel('com.danasense.app/export');

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    try {
      final saved = await _channel.invokeMethod<bool>('save', {
        'name': name,
        'bytes': bytes,
      });
      if (saved != null) return saved;
    } on PlatformException catch (error) {
      if (error.code == 'partial') {
        throw const AppFailure(
          'CSV gagal disimpan dan berkasnya belum lengkap. '
          'Hapus berkas itu, lalu coba lagi.',
        );
      }
    } on MissingPluginException {
      // The same as any other failure.
    }
    throw const AppFailure('CSV gagal disimpan. Coba tempat lain.');
  }
}
