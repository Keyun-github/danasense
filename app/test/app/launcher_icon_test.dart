import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';

String _read(String path) => File('$_res/$path').readAsStringSync();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the adaptive icon has a background, a foreground and a themed layer', () {
    final icon = _read('mipmap-anydpi-v26/ic_launcher.xml');
    final layers = {
      'background': '@color/ic_launcher_background',
      'foreground': '@drawable/ic_launcher_foreground',
      'monochrome': '@drawable/ic_launcher_monochrome',
    };
    for (final MapEntry(key: layer, value: resource) in layers.entries) {
      expect(icon, contains('<$layer android:drawable="$resource" />'));
    }
    expect(
      _read('values/colors.xml'),
      contains('<color name="ic_launcher_background">#000000</color>'),
    );
    for (final name in ['foreground', 'monochrome']) {
      final drawable = _read('drawable/ic_launcher_$name.xml');
      expect(drawable, contains('android:viewportWidth="108"'));
      expect(drawable, contains('android:viewportHeight="108"'));
    }
  });

  // Android 7 has no adaptive icons and shows these files as they are.
  const sizes = {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };
  for (final MapEntry(key: density, value: size) in sizes.entries) {
    test('the $density icon is the wallet on a black tile', () async {
      final bytes = File('$_res/mipmap-$density/ic_launcher.png')
          .readAsBytesSync();
      final codec = await ui.instantiateImageCodec(bytes);
      final image = (await codec.getNextFrame()).image;
      expect((image.width, image.height), (size, size));

      final pixels = (await image.toByteData())!;
      // The colour at a point given as fractions of the icon.
      int argbAt(double x, double y) {
        final offset = ((y * size).floor() * size + (x * size).floor()) * 4;
        final rgba = pixels.getUint32(offset);
        return (rgba >> 8) | ((rgba & 0xFF) << 24);
      }

      expect(argbAt(0, 0), 0, reason: 'the corner is transparent');
      expect(argbAt(0.5, 0.12), 0xFF000000, reason: 'the tile');
      expect(argbAt(0.45, 0.255), 0xFF5AD67D, reason: 'the card');
      expect(argbAt(0.35, 0.6), 0xFFF5F5F7, reason: 'the wallet');
    });
  }
}
