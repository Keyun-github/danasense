import 'package:danasense/core/errors.dart';
import 'package:danasense/features/export/data/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.danasense.app/export');
  const notSaved = 'CSV gagal disimpan. Coba tempat lain.';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, 65]);
  late List<MethodCall> calls;

  setUp(() => calls = []);

  void answer(Object? Function() reply) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return reply();
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  Future<bool> save() => const ChannelFileSaver().save('uang.csv', bytes);

  Matcher failsWith(String message) =>
      throwsA(isA<AppFailure>().having((f) => f.message, 'message', message));

  test('Android gets the name and the bytes', () async {
    answer(() => true);
    expect(await save(), isTrue);
    expect(calls.single.method, 'save');
    expect(calls.single.arguments, {'name': 'uang.csv', 'bytes': bytes});
  });

  test('no place was picked', () async {
    answer(() => false);
    expect(await save(), isFalse);
  });

  test('an unfinished file is left behind', () async {
    answer(() => throw PlatformException(code: 'partial'));
    await expectLater(
      save(),
      failsWith(
        'CSV gagal disimpan dan berkasnya belum lengkap. '
        'Hapus berkas itu, lalu coba lagi.',
      ),
    );
  });

  test('every other failure', () async {
    for (final code in ['failed', 'busy']) {
      answer(() => throw PlatformException(code: code));
      await expectLater(save(), failsWith(notSaved));
    }
    answer(() => null);
    await expectLater(save(), failsWith(notSaved));
  });

  test('a phone without the bridge', () async {
    await expectLater(save(), failsWith(notSaved));
  });
}
