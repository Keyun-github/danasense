import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/errors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../categories/application/categories_controller.dart';
import '../../transactions/application/transactions.dart';
import '../../transactions/domain/transaction_options.dart';
import '../../wallets/application/wallets_controller.dart';
import '../data/receipt_photo_source.dart';
import '../data/scan_repository.dart';
import '../domain/receipt_draft.dart';
import 'receipt_review.dart';

/// Where the user is on the way from a photo to a transaction.
sealed class _Step {
  const _Step();
}

class _Choosing extends _Step {
  const _Choosing();
}

class _Reading extends _Step {
  _Reading(this.photo);

  final Uint8List photo;

  /// Completed to stop the request; its answer no longer counts then.
  final cancel = Completer<void>();
}

class _Failed extends _Step {
  const _Failed(this.photo, this.message);

  final Uint8List photo;
  final String message;
}

class _Reviewing extends _Step {
  _Reviewing(this.photo, this.extractionId, this.receipt);

  final Uint8List photo;
  final String extractionId;
  final ReceiptDraft receipt;

  /// Made once, so saving again after a lost reply sends the same id.
  final String transactionId = const Uuid().v4();
}

/// "Scan struk" (spec §7.1): choose a photo, let the AI read it, check it and
/// save. The photo and the reading never leave this screen's memory.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  _Step _step = const _Choosing();

  /// The camera or gallery is open.
  bool _choosing = false;
  bool _saving = false;

  /// The last save failed. Without a reply it may still have been recorded.
  bool _saveFailed = false;

  @override
  void dispose() {
    if (_step case _Reading(:final cancel)) cancel.complete();
    super.dispose();
  }

  Future<void> _take(PhotoOrigin origin) async {
    // A second tap can arrive before the disabled buttons are drawn.
    if (_choosing) return;
    // An old message would cover the category bar of "Periksa struk".
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _choosing = true);
    await runOrExplain(context, () async {
      try {
        final photo = await ref.read(receiptPhotoSourceProvider).take(origin);
        if (mounted && photo != null) unawaited(_read(photo));
      } finally {
        if (mounted) setState(() => _choosing = false);
      }
    });
  }

  Future<void> _read(Uint8List photo) async {
    final reading = _Reading(photo);
    setState(() => _step = reading);
    _Step next;
    try {
      final scan = await ref
          .read(scanRepositoryProvider)
          .read(photo, cancel: reading.cancel.future);
      if (!mounted) return;
      final unsupported = scan.unsupportedMessage;
      next = unsupported != null
          ? _Failed(photo, unsupported)
          : _Reviewing(
              photo,
              scan.extractionId,
              ReceiptDraft.fromScan(
                scan,
                now: ref.read(clockProvider)(),
                walletId: walletOptions(
                  ref.read(walletsProvider).value ?? const [],
                ).firstOrNull?.id,
              ),
            );
    } on AppFailure catch (failure) {
      next = _Failed(photo, failure.message);
    }
    if (mounted && _step == reading) setState(() => _step = next);
  }

  Future<void> _save(_Reviewing step, ReceiptDraft receipt) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _saveFailed = true;
    });
    try {
      await ref
          .read(transactionActionsProvider)
          .runAndReload(
            () => ref
                .read(scanRepositoryProvider)
                .save(step.transactionId, step.extractionId, receipt),
          );
      _saveFailed = false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Transaksi disimpan')));
    if (mounted) _close();
  }

  /// Not a pop: that would close only a sheet that is open above this screen.
  void _close() => context.go(Routes.home);

  /// ✕ and the back button, where they may not simply close the screen.
  Future<void> _leave() async {
    switch (_step) {
      case _Reading(:final cancel):
        cancel.complete();
        setState(() => _step = const _Choosing());
      case _Reviewing() when !_saving:
        final discard = await confirm(
          context,
          title: 'Buang hasil scan?',
          message: _saveFailed
              ? 'Struk ini mungkin sudah dicatat walau tadi gagal disimpan. '
                    'Cek di Riwayat.'
              : 'Struk ini belum dicatat. Yang sudah kamu isi ikut hilang.',
          action: 'Buang',
        );
        if (!discard || !mounted) return;
        // Shows it in Riwayat if it was recorded. Without internet the old
        // data stays.
        if (_saveFailed) {
          ref.read(transactionActionsProvider).refresh().ignore();
        }
        _close();
      case _Reviewing() || _Choosing() || _Failed():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _step;
    return PopScope<Object?>(
      canPop: step is _Choosing || step is _Failed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: switch (step) {
        _Choosing() => _ChoosePhoto(onTake: _choosing ? null : _take),
        _Reading(:final photo) => _ReadingPhoto(photo),
        _Failed(:final photo, :final message) => _ReadFailed(
          message: message,
          onRetry: () => _read(photo),
          onNewPhoto: () => setState(() => _step = const _Choosing()),
          onManual: () => context.pushReplacement(Routes.transaksiBaru),
        ),
        _Reviewing(:final photo, :final receipt) => ReceiptReview(
          initial: receipt,
          photo: photo,
          wallets: ref.watch(walletsProvider).value ?? const [],
          categories: ref.watch(categoriesProvider).value ?? const [],
          now: ref.watch(clockProvider),
          onSubmit: (receipt) => _save(step, receipt),
        ),
      },
    );
  }
}

/// The page of every step before the review.
class _StepPage extends StatelessWidget {
  const _StepPage({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SheetPage(
      title: 'Scan struk',
      onSave: null,
      saveLabel: null,
      body: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: children,
        ),
      ),
    );
  }
}

const _bigButton = Size.fromHeight(56);

class _ChoosePhoto extends StatelessWidget {
  const _ChoosePhoto({required this.onTake});

  /// Null while the camera or gallery is open.
  final void Function(PhotoOrigin origin)? onTake;

  @override
  Widget build(BuildContext context) {
    final onTake = this.onTake;
    return _StepPage(
      children: [
        FilledButton.icon(
          onPressed: onTake == null ? null : () => onTake(PhotoOrigin.camera),
          style: FilledButton.styleFrom(
            minimumSize: _bigButton,
            textStyle: AppTypography.button,
          ),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Foto struk'),
        ),
        OutlinedButton.icon(
          onPressed: onTake == null ? null : () => onTake(PhotoOrigin.gallery),
          style: OutlinedButton.styleFrom(
            minimumSize: _bigButton,
            textStyle: AppTypography.button,
          ),
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Pilih dari galeri'),
        ),
        Text(
          'Foto dikirim ke layanan AI untuk dibaca. DanaSense tidak '
          'menyimpan fotonya.',
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(
            color: AppColors.of(context).ink2,
          ),
        ),
      ],
    );
  }
}

class _ReadingPhoto extends StatelessWidget {
  const _ReadingPhoto(this.photo);

  final Uint8List photo;

  @override
  Widget build(BuildContext context) {
    return _StepPage(
      children: [
        SizedBox(
          height: 240,
          child: Image.memory(photo, excludeFromSemantics: true),
        ),
        const SizedBox(height: 4),
        const Center(child: CircularProgressIndicator()),
        Semantics(
          liveRegion: true,
          child: Text(
            'Membaca struk…',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: AppColors.of(context).ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReadFailed extends StatelessWidget {
  const _ReadFailed({
    required this.message,
    required this.onRetry,
    required this.onNewPhoto,
    required this.onManual,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onNewPhoto;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return _StepPage(
      children: [
        Icon(Icons.receipt_long_outlined, size: 48, color: colors.ink3),
        Semantics(
          liveRegion: true,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: colors.ink),
          ),
        ),
        const SizedBox(height: 4),
        FilledButton(
          onPressed: onRetry,
          style: FilledButton.styleFrom(minimumSize: _bigButton),
          child: const Text('Coba lagi'),
        ),
        OutlinedButton(
          onPressed: onNewPhoto,
          style: OutlinedButton.styleFrom(minimumSize: _bigButton),
          child: const Text('Foto ulang'),
        ),
        TextButton(onPressed: onManual, child: const Text('Catat manual')),
      ],
    );
  }
}
