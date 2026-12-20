import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time, replaceable in tests.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);
