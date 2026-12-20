import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/content_width.dart';
import '../application/wallets_controller.dart';
import '../domain/wallet.dart';
import 'wallet_form.dart';

/// "Dompet baru", or "Ubah dompet" when [walletId] is set.
class WalletFormScreen extends ConsumerWidget {
  const WalletFormScreen({super.key, this.walletId});

  final String? walletId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = walletId;
    final wallet = ref
        .watch(walletsProvider)
        .value
        ?.where((w) => w.id == id)
        .firstOrNull;

    Future<void> save(WalletDraft draft) async {
      final controller = ref.read(walletsProvider.notifier);
      await (id == null
          ? controller.create(draft)
          : controller.edit(id, draft));
      if (!context.mounted) return;
      context.canPop() ? context.pop() : context.go(Routes.dompet);
    }

    return Scaffold(
      appBar: AppBar(title: Text(id == null ? 'Dompet baru' : 'Ubah dompet')),
      body: ContentWidth(
        child: id != null && wallet == null
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Dompet tidak ditemukan.',
                  textAlign: TextAlign.center,
                ),
              )
            : SingleChildScrollView(
                // Edge to edge: keep Simpan clear of the system navigation bar.
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                child: WalletForm(
                  initial: wallet,
                  submitLabel: 'Simpan',
                  onSubmit: save,
                ),
              ),
      ),
    );
  }
}
