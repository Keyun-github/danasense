import 'package:material_ui/material_ui.dart';

import '../../app/setup_status.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/big_amount.dart';
import '../../core/widgets/solid/solid_surface.dart';
import '../wallets/domain/wallet.dart';
import 'scan_gate.dart';

/// The black balance card of Beranda: the total of [wallets] (the active ones),
/// and the "Tambah" and Scan buttons.
class BalanceHero extends StatelessWidget {
  const BalanceHero({
    super.key,
    required this.wallets,
    required this.status,
    required this.onAdd,
  });

  final List<Wallet> wallets;
  final SetupStatus? status;
  final VoidCallback onAdd;

  static const _gap = 10.0;

  /// Width a button needs for [label]: icon 20, gap 8, padding 2 x 20.
  double _needed(BuildContext context, String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: AppTypography.button),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return painter.width + 20 + 8 + 40;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final total = wallets.fold(0, (sum, wallet) => sum + wallet.balance);
    final status = this.status;
    final tambah = FilledButton.icon(
      onPressed: onAdd,
      icon: const Icon(Icons.add_rounded, size: 20),
      label: const Text('Tambah'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: const StadiumBorder(),
        backgroundColor: colors.heroAction,
        foregroundColor: colors.onHeroAction,
        textStyle: AppTypography.button,
      ),
    );
    return SolidSurface(
      color: colors.hero,
      bordered: false,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Total saldo',
              style: AppTypography.heroLabel.copyWith(
                color: colors.onHeroSecondary,
              ),
            ),
            const SizedBox(height: 4),
            BigAmount(
              total,
              textKey: const Key('total-balance'),
              style: AppTypography.heroAmount,
              color: colors.onHero,
              currencyStyle: AppTypography.heroCurrency,
              currencyColor: colors.onHeroSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              'Dari ${wallets.length} dompet aktif',
              style: AppTypography.caption.copyWith(
                color: colors.onHeroSecondary,
              ),
            ),
            const SizedBox(height: 18),
            if (status == null)
              tambah
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final half = (constraints.maxWidth - _gap) / 2;
                  // Both labels must fit a half-width button.
                  final fits =
                      _needed(context, ScanGate.labelOf(status)) <= half &&
                      _needed(context, 'Tambah') <= half;
                  final scan = ScanGate(status: status);
                  if (fits) {
                    return Row(
                      spacing: _gap,
                      children: [
                        Expanded(child: tambah),
                        Expanded(child: scan),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: _gap,
                    children: [tambah, scan],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
