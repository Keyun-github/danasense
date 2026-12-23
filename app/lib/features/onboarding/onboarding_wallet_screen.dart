import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/glass/large_title_scaffold.dart';
import '../auth/presentation/sign_out_button.dart';
import '../wallets/application/wallets_controller.dart';
import '../wallets/presentation/wallet_form.dart';

/// First step for a new user. The router moves on once a wallet exists.
class OnboardingWalletScreen extends ConsumerWidget {
  const OnboardingWalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LargeTitleScaffold(
      title: 'Buat dompet pertama',
      actions: const [SignOutButton()],
      namesRoute: true,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Text(
              'Dompet adalah tempat uangmu: rekening bank, e-wallet, atau '
              'tunai. Kamu bisa menambah dompet lain nanti.',
              style: AppTypography.body.copyWith(
                color: AppColors.of(context).ink2,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: WalletForm(
            submitLabel: 'Simpan & lanjut',
            onSubmit: (draft) =>
                ref.read(walletsProvider.notifier).create(draft),
          ),
        ),
      ],
    );
  }
}
