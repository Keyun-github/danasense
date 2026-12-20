import 'package:material_ui/material_ui.dart';

import '../errors.dart';

/// Runs a write from a list screen and shows a SnackBar when it is rejected.
Future<void> runOrExplain(
  BuildContext context,
  Future<void> Function() write,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await write();
  } on AppFailure catch (failure) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure.message)));
  }
}

/// True only when the user taps [action].
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Confirms and deletes. When the row is still in use, offers to archive it
/// instead.
Future<void> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  required String inUseMessage,
  required Future<void> Function() delete,
  required Future<void> Function() archive,
}) async {
  if (!await confirm(
        context,
        title: title,
        message: message,
        action: 'Hapus',
      ) ||
      !context.mounted) {
    return;
  }

  var inUse = false;
  await runOrExplain(context, () async {
    try {
      await delete();
    } on AppFailure catch (failure) {
      if (!failure.offersArchive) rethrow;
      inUse = true;
    }
  });
  if (!inUse || !context.mounted) return;

  if (await confirm(
        context,
        title: 'Tidak bisa dihapus',
        message: inUseMessage,
        action: 'Arsipkan',
      ) &&
      context.mounted) {
    await runOrExplain(context, archive);
  }
}
