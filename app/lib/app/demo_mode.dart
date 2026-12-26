import 'dart:typed_data';

import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the web demo for the portfolio changes in the screens it shares with
/// the real app.
class DemoMode {
  const DemoMode({required this.samples, required this.openSource});

  final List<DemoSample> samples;

  /// Opens the code on GitHub.
  final VoidCallback openSource;
}

/// A receipt or proof that can be opened instead of taking a photo.
class DemoSample {
  const DemoSample({
    required this.title,
    required this.subtitle,
    required this.photo,
  });

  final String title;
  final String subtitle;
  final Uint8List photo;
}

/// Null in the real app.
final demoModeProvider = Provider<DemoMode?>((ref) => null);
