import 'package:material_ui/material_ui.dart';

import '../errors.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'glass/glass_surface.dart';
import 'route_title.dart';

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

/// Once the next frame is drawn, scrolls the widget at [key] into view, moving
/// no further than needed. For a save error above the part being edited.
void revealAfterBuild(GlobalKey key) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    for (final policy in const [
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    ]) {
      final context = key.currentContext;
      if (context == null) return;
      Scrollable.ensureVisible(context, alignmentPolicy: policy);
    }
  });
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
    builder: (context) {
      final colors = AppColors.of(context);
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassSurface(
          level: GlassLevel.strong,
          blur: true,
          floating: true,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RouteTitle(
                  child: Text(
                    title,
                    style: AppTypography.sheetTitle.copyWith(color: colors.ink),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: AppTypography.body.copyWith(color: colors.ink2),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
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
              ],
            ),
          ),
        ),
      );
    },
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
