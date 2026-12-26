import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/demo_mode.dart';
import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../categories/application/categories_controller.dart';
import '../../transactions/application/transactions.dart';
import '../../transactions/domain/transaction_options.dart';
import '../../wallets/application/wallets_controller.dart';
import '../application/incoming_photo.dart';
import '../data/receipt_photo_source.dart';
import '../data/scan_repository.dart';
import '../domain/proof_draft.dart';
import '../domain/receipt_draft.dart';
import '../domain/scan_result.dart';
import 'proof_review.dart';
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

/// The proof is a transaction already, so there is nothing to check or save.
class _Recorded extends _Step {
  const _Recorded(this.occurredAt);

  /// Null when it was not read.
  final DateTime? occurredAt;
}

/// The user checks what was read.
sealed class _Reviewing extends _Step {
  _Reviewing(this.photo, this.extractionId);

  final Uint8List photo;
  final String extractionId;

  /// Made once, so saving again after a lost reply sends the same id.
  final String transactionId = const Uuid().v4();

  /// The last save failed. Without a reply it may still have been recorded.
  bool saveFailed = false;

  /// What the user knows it as.
  String get document;
}

class _ReviewingReceipt extends _Reviewing {
  _ReviewingReceipt(super.photo, super.extractionId, this.receipt);

  final ReceiptDraft receipt;

  @override
  String get document => 'Struk';
}

class _ReviewingProof extends _Reviewing {
  _ReviewingProof(super.photo, super.extractionId, this.proof);

  final ProofDraft proof;

  @override
  String get document => 'Bukti';
}

/// "Scan": choose a photo of a receipt or proof, let the AI read it, check it
/// and save. The photo and the reading never leave this screen's memory.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  _Step _step = const _Choosing();

  /// The camera or gallery is open.
  bool _choosing = false;

  /// Goes up with every photo asked for. What the camera brings after a shared
  /// photo no longer counts.
  int _choice = 0;
  bool _saving = false;

  /// "Buang hasil scan?" is open.
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    // The photo that opened this screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _receive());
  }

  @override
  void dispose() {
    if (_step case _Reading(:final cancel)) cancel.complete();
    super.dispose();
  }

  Future<void> _take(PhotoOrigin origin) async {
    // A second tap can arrive before the disabled buttons are drawn.
    if (_choosing) return;
    // An old message would cover the lower end of the review.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final choice = ++_choice;
    bool counts() => mounted && choice == _choice;
    setState(() => _choosing = true);
    await runOrExplain(context, () async {
      try {
        final photo = await ref.read(receiptPhotoSourceProvider).take(origin);
        if (counts() && photo != null) unawaited(_read(photo));
      } on AppFailure {
        if (counts()) rethrow;
      } finally {
        if (counts()) setState(() => _choosing = false);
      }
    });
  }

  Uint8List? _takeIncoming() => ref.read(incomingPhotoProvider.notifier).take();

  /// Reads the photo that another app shared, if this screen may give up what it
  /// shows.
  Future<void> _receive() async {
    // Another screen gets it when this one is closing. An open question decides
    // about it too.
    if (!mounted || !_isOpen || _asking) return;
    if (ref.read(incomingPhotoProvider) == null) return;
    if (_saving) {
      _takeIncoming();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tunggu sampai selesai disimpan, lalu bagikan lagi.'),
          ),
        );
      return;
    }
    if (_step case final _Reviewing step when !await _mayDiscard(step)) return;
    if (_takeIncoming() case final photo?) _readShared(photo);
  }

  void _readShared(Uint8List photo) {
    _closeAbove();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (_step case _Reading(:final cancel)) cancel.complete();
    _choice++;
    _choosing = false;
    unawaited(_read(photo));
  }

  Future<void> _read(Uint8List photo) async {
    final reading = _Reading(photo);
    setState(() => _step = reading);
    final repository = ref.read(scanRepositoryProvider);
    _Step next;
    try {
      final scan = await repository.read(photo, cancel: reading.cancel.future);
      if (!mounted || _step != reading) return;
      final feeCategoryId =
          scan.kind == DocumentKind.bcaTransfer && !scan.alreadyRecorded
          ? await _feeCategory(repository)
          : null;
      if (!mounted || _step != reading) return;
      next = _stepAfter(scan, photo, feeCategoryId);
    } on AppFailure catch (failure) {
      next = _Failed(photo, failure.message);
    }
    if (mounted && _step == reading) setState(() => _step = next);
  }

  /// Null as well when it cannot be loaded: then the user chooses it.
  Future<String?> _feeCategory(ScanRepository repository) async {
    try {
      return await repository.adminFeeCategory();
    } on AppFailure {
      return null;
    }
  }

  _Step _stepAfter(ScanResult scan, Uint8List photo, String? feeCategoryId) {
    if (scan.unsupportedMessage case final message?) {
      return _Failed(photo, message);
    }
    if (scan.alreadyRecorded) return _Recorded(scan.occurredAt);
    final now = ref.read(clockProvider)();
    final walletId = walletOptions(ref.read(walletsProvider).value ?? const [])
        .firstOrNull
        ?.id;
    return scan.kind == DocumentKind.receipt
        ? _ReviewingReceipt(
            photo,
            scan.extractionId,
            ReceiptDraft.fromScan(scan, now: now, walletId: walletId),
          )
        : _ReviewingProof(
            photo,
            scan.extractionId,
            ProofDraft.fromScan(
              scan,
              now: now,
              walletId: walletId,
              feeCategoryId: feeCategoryId,
              categories: ref.read(categoriesProvider).value ?? const [],
            ),
          );
  }

  Future<void> _save(
    _Reviewing step,
    Future<void> Function(ScanRepository repository) write,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    step.saveFailed = true;
    try {
      await ref
          .read(transactionActionsProvider)
          .runAndReload(() => write(ref.read(scanRepositoryProvider)));
      step.saveFailed = false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Transaksi disimpan')));
    if (mounted) _close();
  }

  /// Opens the month of the proof in Riwayat, with fresh data: it can have been
  /// recorded on another phone.
  void _showRecorded(DateTime? occurredAt) {
    ref
        .read(historyMonthProvider.notifier)
        .select(monthOf(occurredAt ?? ref.read(clockProvider)()));
    ref.read(transactionActionsProvider).refresh().ignore();
    context.go(Routes.riwayat);
  }

  /// False once it is closing, although it is still drawn then.
  bool get _isOpen => ModalRoute.of(context)?.isActive ?? false;

  /// Closes sheets and screens that are open above this one.
  void _closeAbove() {
    final route = ModalRoute.of(context);
    Navigator.of(context).popUntil((above) => above == route);
  }

  /// What was open under this screen, such as a form, is still there.
  void _close() {
    if (!_isOpen) return;
    _closeAbove();
    context.canPop() ? context.pop() : context.go(Routes.home);
  }

  void _chooseAgain() => setState(() => _step = const _Choosing());

  /// ✕ and the back button, where they may not simply close the screen.
  Future<void> _leave() async {
    switch (_step) {
      case _Reading(:final cancel):
        cancel.complete();
        _chooseAgain();
      case final _Reviewing step when !_saving:
        if (!await _mayDiscard(step)) return;
        final shared = _takeIncoming();
        shared == null ? _close() : _readShared(shared);
      case _Reviewing() || _Choosing() || _Failed() || _Recorded():
        break;
    }
  }

  /// Asks before what the user filled in is lost. When it may not go, a photo
  /// that was shared meanwhile is dropped.
  Future<bool> _mayDiscard(_Reviewing step) async {
    _asking = true;
    final discard = await confirm(
      context,
      title: 'Buang hasil scan?',
      message: step.saveFailed
          ? '${step.document} ini mungkin sudah dicatat walau tadi gagal '
                'disimpan. Cek di Riwayat.'
          : '${step.document} ini belum dicatat. Yang sudah kamu isi ikut '
                'hilang.',
      action: 'Buang',
    );
    _asking = false;
    if (!mounted) return false;
    if (!discard) {
      _takeIncoming();
      return false;
    }
    // Shows it in Riwayat if it was recorded. Without internet the old data
    // stays.
    if (step.saveFailed) {
      ref.read(transactionActionsProvider).refresh().ignore();
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(incomingPhotoProvider, (_, photo) {
      if (photo != null) unawaited(_receive());
    });
    final step = _step;
    final demo = ref.watch(demoModeProvider);
    return PopScope<Object?>(
      canPop: step is! _Reading && step is! _Reviewing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: switch (step) {
        _Choosing() when demo != null => _ChooseSample(
          samples: demo.samples,
          onOpen: (sample) => _read(sample.photo),
        ),
        _Choosing() => _ChoosePhoto(onTake: _choosing ? null : _take),
        _Reading(:final photo) => _ReadingPhoto(
          photo,
          label: demo == null ? 'Membaca foto…' : 'Membuka hasil contoh…',
        ),
        _Failed(:final photo, :final message) => _ReadFailed(
          message: message,
          onRetry: () => _read(photo),
          onNewPhoto: _chooseAgain,
          onManual: () => context.pushReplacement(Routes.transaksiBaru),
        ),
        _Recorded(:final occurredAt) => _AlreadyRecorded(
          onHistory: () => _showRecorded(occurredAt),
          onAnother: _chooseAgain,
        ),
        _ReviewingReceipt(:final photo, :final receipt) => ReceiptReview(
          // Another photo is another review.
          key: ValueKey(step.transactionId),
          initial: receipt,
          photo: photo,
          wallets: ref.watch(walletsProvider).value ?? const [],
          categories: ref.watch(categoriesProvider).value ?? const [],
          now: ref.watch(clockProvider),
          onSubmit: (receipt) => _save(
            step,
            (repository) =>
                repository.save(step.transactionId, step.extractionId, receipt),
          ),
        ),
        _ReviewingProof(:final photo, :final proof) => ProofReview(
          key: ValueKey(step.transactionId),
          initial: proof,
          photo: photo,
          wallets: ref.watch(walletsProvider).value ?? const [],
          categories: ref.watch(categoriesProvider).value ?? const [],
          now: ref.watch(clockProvider),
          onCreateWallet: () => context.push(Routes.dompetBaru),
          onSubmit: (proof) => _save(
            step,
            (repository) => repository.saveProof(
              step.transactionId,
              step.extractionId,
              proof,
            ),
          ),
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
      title: 'Scan',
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
          label: const Text(
            'Foto struk atau bukti',
            textAlign: TextAlign.center,
          ),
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

/// The web demo has no camera and no AI: it opens a prepared reading.
class _ChooseSample extends StatelessWidget {
  const _ChooseSample({required this.samples, required this.onOpen});

  final List<DemoSample> samples;
  final void Function(DemoSample sample) onOpen;

  @override
  Widget build(BuildContext context) {
    return _StepPage(
      children: [
        FormCell(
          children: [
            for (final sample in samples)
              _SampleRow(sample, onTap: () => onOpen(sample)),
          ],
        ),
        Text(
          'Di demo ini hasil bacanya sudah disiapkan. Di aplikasi Android, '
          'foto struk atau bukti dibaca oleh AI.',
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(
            color: AppColors.of(context).ink2,
          ),
        ),
      ],
    );
  }
}

class _SampleRow extends StatelessWidget {
  const _SampleRow(this.sample, {required this.onTap});

  final DemoSample sample;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.separator),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.memory(
                      sample.photo,
                      width: 44,
                      height: 56,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        sample.title,
                        style: AppTypography.body.copyWith(color: colors.ink),
                      ),
                      Text(
                        sample.subtitle,
                        style: AppTypography.caption.copyWith(
                          color: colors.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: colors.ink3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadingPhoto extends StatelessWidget {
  const _ReadingPhoto(this.photo, {required this.label});

  final Uint8List photo;
  final String label;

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
            label,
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

/// A page that says one thing, with what the user can do about it.
class _MessagePage extends StatelessWidget {
  const _MessagePage({required this.message, required this.actions});

  final String message;
  final List<Widget> actions;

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
        ...actions,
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
  Widget build(BuildContext context) => _MessagePage(
    message: message,
    actions: [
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

class _AlreadyRecorded extends StatelessWidget {
  const _AlreadyRecorded({required this.onHistory, required this.onAnother});

  final VoidCallback onHistory;
  final VoidCallback onAnother;

  @override
  Widget build(BuildContext context) => _MessagePage(
    message: 'Bukti ini sudah tercatat. Cek di Riwayat.',
    actions: [
      FilledButton(
        onPressed: onHistory,
        style: FilledButton.styleFrom(minimumSize: _bigButton),
        child: const Text('Buka Riwayat'),
      ),
      OutlinedButton(
        onPressed: onAnother,
        style: OutlinedButton.styleFrom(minimumSize: _bigButton),
        child: const Text('Scan yang lain'),
      ),
    ],
  );
}
