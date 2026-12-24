import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_style.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/transaction_options.dart';

/// [walletOptions] with their balances, for a picker.
List<Choice<String>> walletChoices(
  List<Wallet> all, {
  String? keepId,
  String? exceptId,
}) => [
  for (final wallet in walletOptions(all, keepId: keepId, exceptId: exceptId))
    Choice(
      wallet.id,
      wallet.archived ? '${wallet.name} (diarsipkan)' : wallet.name,
      trailing: ' · ${formatRupiah(wallet.balance)}',
    ),
];

/// [categoryOptions] for a picker, subs indented.
List<Choice<String>> categoryChoices(
  List<Category> all,
  CategoryType type, {
  Set<String> keepIds = const {},
}) => [
  for (final row in categoryOptions(all, type, keepIds: keepIds))
    Choice(
      row.category.id,
      row.category.archived
          ? '${row.category.name} (diarsipkan)'
          : row.category.name,
      depth: row.depth,
    ),
];

/// A labelled text field that fills a row of a [FormCell].
InputDecoration cellTextDecoration(String label) => cellFieldDecoration(
  labelText: label,
  contentPadding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
).copyWith(counterText: '');

/// A 24-dp circle with the category's glyph on its colour, as in Riwayat.
/// Neutral while there is no category.
class CategoryDot extends StatelessWidget {
  const CategoryDot(this.category, {super.key});

  final Category? category;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final category = this.category;
    final (:glyph, :fill) = category == null
        ? (glyph: colors.ink2, fill: colors.well)
        : categoryTint(category.color, colors, Theme.of(context).brightness);
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: Icon(
        category == null
            ? Icons.category_outlined
            : categoryIcon(category.icon),
        size: 14,
        color: glyph,
      ),
    );
  }
}

/// Says that the balance of [wallets] will not change, because the transaction
/// is dated before their opening balance. Nothing when [wallets] is empty.
class BalanceNotice extends StatelessWidget {
  const BalanceNotice(this.wallets, {super.key});

  /// From [walletsNotAffected].
  final List<Wallet> wallets;

  @override
  Widget build(BuildContext context) {
    if (wallets.isEmpty) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    final names = wallets.map((wallet) => wallet.name).join(' dan ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: colors.ink2),
          Expanded(
            child: Text(
              'Waktu ini sebelum saldo awal $names. Transaksi tetap dicatat, '
              'tetapi saldo $names tidak berubah.',
              style: AppTypography.caption.copyWith(color: colors.ink2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown in place of a picker that has nothing to offer, with the way out.
class NothingToChoose extends StatelessWidget {
  const NothingToChoose({
    super.key,
    required this.message,
    required this.action,
    required this.onPressed,
  });

  final String message;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(message),
        OutlinedButton(onPressed: onPressed, child: Text(action)),
      ],
    );
  }
}
