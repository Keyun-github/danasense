/// Waits for a reload after a write without failing, and not for long: the
/// write is saved, and a failed or slow reload stays in its provider for the
/// screen to show.
Future<void> settled(Future<Object?> reload) =>
    reload.timeout(const Duration(seconds: 10)).then((_) {}, onError: (_) {});
