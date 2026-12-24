import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../application/csv_export.dart';

/// Exports every transaction, and shows how it goes at the bottom of whatever
/// screen is open.
Future<void> exportCsv(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  void show(String message, {Duration duration = const Duration(seconds: 4)}) =>
      messenger.showSnackBar(
        SnackBar(content: Text(message), duration: duration),
      );

  messenger.clearSnackBars();
  // Reading takes as long as it takes; this is removed below.
  show('Menyiapkan CSV…', duration: const Duration(days: 1));
  String? message;
  try {
    message = switch (await ref.read(csvExportProvider).run()) {
      null => null,
      0 => 'Belum ada transaksi untuk diekspor.',
      final count => '${formatCount(count)} transaksi disimpan.',
    };
  } on AppFailure catch (failure) {
    message = failure.message;
  }
  messenger.clearSnackBars();
  if (message != null) show(message);
}
