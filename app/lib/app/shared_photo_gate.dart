import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/errors.dart';
import '../features/auth/application/current_user.dart';
import '../features/scan/application/incoming_photo.dart';
import '../features/scan/data/shared_photo_source.dart';
import 'router.dart';
import 'setup_status.dart';

/// Decides when a photo from the share menu may be read (Phase 5 spec §7.5):
/// not before the user is signed in and has a wallet and a category. The scan
/// screen decides the rest.
class SharedPhotoGate extends ConsumerStatefulWidget {
  const SharedPhotoGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SharedPhotoGate> createState() => _SharedPhotoGateState();
}

class _SharedPhotoGateState extends ConsumerState<SharedPhotoGate> {
  late final GoRouter _router = ref.read(routerProvider);
  late final StreamSubscription<Uint8List> _photos;

  /// Waits until the wallets and categories are known.
  Uint8List? _waiting;

  @override
  void initState() {
    super.initState();
    _photos = ref.read(sharedPhotoSourceProvider).photos.listen((photo) {
      _waiting = photo;
      _decide();
    }, onError: (Object error) => _say(AppFailure.from(error).message));
    _router.routerDelegate.addListener(_decideSoon);
    ref
      ..listenManual(setupStatusProvider, (_, _) => _decideSoon())
      ..listenManual(currentUserIdProvider, (_, _) => _waiting = null);
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_decideSoon);
    unawaited(_photos.cancel());
    super.dispose();
  }

  /// The router can report a change in the middle of a build.
  void _decideSoon() {
    if (_waiting != null) scheduleMicrotask(_decide);
  }

  void _decide() {
    final photo = _waiting;
    if (photo == null || !mounted) return;
    final userId = ref.read(currentUserIdProvider);
    final setup = knownSetup(ref.read(setupStatusProvider));
    final known = setup != null && setup.userId == userId;
    if (userId == null || (known && !setup.isComplete)) {
      _waiting = null;
      _say('Selesaikan dulu pengaturan awal, lalu bagikan lagi.');
      return;
    }
    final screens = _router.routerDelegate.currentConfiguration.matches;
    bool shows(String path) => screens.any((m) => m.matchedLocation == path);
    // The loading screen is about to be replaced, with all that is above it.
    if (!known || screens.isEmpty || shows(Routes.memuat)) return;

    _waiting = null;
    final onItsWay = ref.read(incomingPhotoProvider) != null;
    ref.read(incomingPhotoProvider.notifier).offer(photo);
    if (!onItsWay && !shows(Routes.scan)) unawaited(_router.push(Routes.scan));
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => widget.child;
}
