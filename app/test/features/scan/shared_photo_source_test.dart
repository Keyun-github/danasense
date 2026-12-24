import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/scan/data/shared_photo_source.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.danasense.app/share');
  const unreadable = 'Foto tidak bisa dibaca. Coba foto lain.';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// What Android answers to each `take`, in order; after that nothing waits.
  late List<FutureOr<Uint8List?> Function()> answers;
  late int asked;

  /// Photos as their bytes, failures as their text.
  late List<Object> events;

  setUp(() {
    answers = [];
    asked = 0;
    events = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'take');
      asked++;
      return answers.isEmpty ? null : await answers.removeAt(0)();
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  Uint8List bytes(int value) => Uint8List.fromList([value]);

  void listen({
    Future<Uint8List> Function(Uint8List photo)? shrink,
    Duration timeout = const Duration(seconds: 15),
  }) {
    final source = ChannelSharedPhotoSource(
      shrink: shrink ?? (photo) async => Uint8List.fromList([...photo, 0]),
      timeout: timeout,
    );
    final subscription = source.photos.listen(
      events.add,
      onError: (Object error) => events.add((error as AppFailure).message),
    );
    addTearDown(subscription.cancel);
  }

  /// Android says that a photo came in.
  Future<void> arrive() async {
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('arrived')),
      (_) {},
    );
    await pumpEventQueue();
  }

  test('the photo the app was opened with, made small', () async {
    answers = [() => bytes(1)];
    listen();
    await pumpEventQueue();
    expect(events, [
      [1, 0],
    ]);
  });

  test('nothing waits: no event', () async {
    listen();
    await pumpEventQueue();
    expect(asked, 1);
    expect(events, isEmpty);
  });

  test('a photo that comes in while the app is open', () async {
    listen();
    await pumpEventQueue();
    answers = [() => bytes(2)];
    await arrive();
    expect(events, [
      [2, 0],
    ]);
  });

  test('one that comes in while another is fetched is not lost', () async {
    final first = Completer<Uint8List>();
    answers = [() => first.future, () => bytes(2)];
    listen();
    await arrive();
    first.complete(bytes(1));
    await pumpEventQueue();
    expect(events.last, [2, 0]);
  });

  test('asking once too often loses nothing', () async {
    // The first request already got the photo that `arrived` is about.
    final first = Completer<Uint8List>();
    answers = [() => first.future, () => null];
    listen();
    await arrive();
    expect(asked, 2);
    first.complete(bytes(1));
    await pumpEventQueue();
    expect(events, [
      [1, 0],
    ]);
  });

  test('an older photo that is slow does not replace a newer one', () async {
    final slow = Completer<Uint8List>();
    answers = [() => bytes(1), () => bytes(2)];
    listen(
      shrink: (photo) => photo.first == 1 ? slow.future : Future.value(photo),
    );
    await arrive();
    slow.complete(bytes(9));
    await pumpEventQueue();
    expect(events, [
      [2],
    ]);
  });

  group('a photo that cannot be used is said, and the next one comes', () {
    Future<void> expectNextOneComes() async {
      expect(events, [unreadable]);
      answers = [() => bytes(3)];
      await arrive();
      expect(events, [
        unreadable,
        [3, 0],
      ]);
    }

    test('Android cannot read it', () async {
      answers = [() => throw PlatformException(code: 'unreadable')];
      listen();
      await pumpEventQueue();
      await expectNextOneComes();
    });

    for (final (name, shrunk) in [
      ('broken bytes', () => throw const FormatException('no image')),
      ('an empty result', () => Uint8List(0)),
    ]) {
      test(name, () async {
        answers = [() => bytes(1)];
        listen(
          shrink: (photo) async =>
              photo.first == 1 ? shrunk() : Uint8List.fromList([...photo, 0]),
        );
        await pumpEventQueue();
        await expectNextOneComes();
      });
    }

    test('no answer in time', () async {
      answers = [() => Completer<Uint8List>().future];
      listen(timeout: const Duration(milliseconds: 20));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await expectNextOneComes();
    });
  });

  test('a phone without the bridge: no event and no error', () async {
    messenger.setMockMethodCallHandler(channel, null);
    listen();
    await pumpEventQueue();
    expect(events, isEmpty);
  });
}
