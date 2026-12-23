import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/glass/sheet_page.dart';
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

    final title = id == null ? 'Dompet baru' : 'Ubah dompet';
    if (id != null && wallet == null) {
      return SheetPage(
        title: title,
        onSave: null,
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Dompet tidak ditemukan.', textAlign: TextAlign.center),
        ),
      );
    }

    return WalletForm(sheetTitle: title, initial: wallet, onSubmit: save);
  }
}
