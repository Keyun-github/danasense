import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/widgets/content_width.dart';
import '../../../core/widgets/feedback.dart';
import '../../categories/application/categories_controller.dart';
import '../../wallets/application/wallets_controller.dart';
import '../application/transactions.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';
import 'transaction_form.dart';

/// "Tambah transaksi", or "Ubah …" when [transactionId] is set. The transaction
/// comes from the month shown in Riwayat.
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key, this.transactionId});

  final String? transactionId;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  bool get _isNew => widget.transactionId == null;

  /// Made once, so saving again after a lost reply sends the same id.
  late final String _id = widget.transactionId ?? const Uuid().v4();
  late final DateTime _month = ref.read(historyMonthProvider);

  /// Kept from when it was first found: after a save, the reloaded month may no
  /// longer contain it.
  Transaction? _initial;

  /// A save or delete is running, so another one must not start.
  bool _busy = false;

  Future<void> _whileBusy(Future<void> Function() write) async {
    setState(() => _busy = true);
    try {
      await write();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(TransactionDraft draft) async {
    final actions = ref.read(transactionActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    await _whileBusy(
      () => _isNew ? actions.create(_id, draft) : actions.edit(_id, draft),
    );
    _close(messenger, 'Transaksi disimpan');
  }

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await confirm(
      context,
      title: 'Hapus transaksi?',
      message:
          'Saldo dompet akan menyesuaikan. Transaksi yang dihapus tidak bisa '
          'dikembalikan.',
      action: 'Hapus',
    );
    if (!confirmed || !mounted) return;
    await runOrExplain(context, () async {
      await _whileBusy(() => ref.read(transactionActionsProvider).delete(_id));
      _close(messenger, 'Transaksi dihapus');
    });
  }

  /// Says it even when this screen is already gone: the user went back, or the
  /// reload after the write failed. Then there is nothing left to close.
  void _close(ScaffoldMessengerState messenger, String message) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    context.canPop() ? context.pop() : context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    var loading = false;
    if (!_isNew && _initial == null) {
      final month = ref.watch(monthTransactionsProvider(_month));
      _initial = month.value?.where((t) => t.id == _id).firstOrNull;
      loading = _initial == null && month.isLoading;
    }
    final type = _initial?.type;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isNew
              ? 'Tambah transaksi'
              : 'Ubah ${type?.label.toLowerCase() ?? 'transaksi'}',
        ),
        actions: [
          if (type != null)
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: ContentWidth(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : !_isNew && type == null
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Transaksi tidak ditemukan.',
                  textAlign: TextAlign.center,
                ),
              )
            : SingleChildScrollView(
                // Edge to edge: keep Simpan clear of the system navigation bar.
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                child: AbsorbPointer(
                  absorbing: _busy,
                  child: TransactionForm(
                    initial: _initial,
                    wallets: ref.watch(walletsProvider).value ?? const [],
                    categories: ref.watch(categoriesProvider).value ?? const [],
                    now: ref.watch(clockProvider),
                    onSubmit: _save,
                    onCreateWallet: () => context.push(Routes.dompetBaru),
                    onCreateCategory: (type) =>
                        context.push(Routes.kategoriBaruFor(type)),
                  ),
                ),
              ),
      ),
    );
  }
}
