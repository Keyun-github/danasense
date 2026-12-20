import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/content_width.dart';
import '../auth/presentation/sign_out_button.dart';
import '../wallets/application/wallets_controller.dart';
import '../wallets/presentation/wallet_form.dart';

/// First step for a new user. The router moves on once a wallet exists.
class OnboardingWalletScreen extends ConsumerWidget {
  const OnboardingWalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat dompet pertama'),
        actions: const [SignOutButton()],
      ),
      body: ContentWidth(
        child: SingleChildScrollView(
          // Edge to edge: keep Simpan clear of the system navigation bar.
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  'Dompet adalah tempat uangmu: rekening bank, e-wallet, atau '
                  'tunai. Kamu bisa menambah dompet lain nanti.',
                ),
              ),
              WalletForm(
                submitLabel: 'Simpan & lanjut',
                onSubmit: (draft) =>
                    ref.read(walletsProvider.notifier).create(draft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
