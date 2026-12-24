import 'package:material_ui/material_ui.dart';

import '../money.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'glass/sheet_page.dart';
import 'solid/form_cell.dart';

/// Opens a sheet that changes one part of the screen below it.
Future<T?> openEditSheet<T>(BuildContext context, Widget sheet) =>
    Navigator.of(context).push(
      sheetRoute<T>(
        reduceMotion: MediaQuery.disableAnimationsOf(context),
        child: sheet,
      ),
    );

/// The digits of [amount] for a rupiah field; empty for nothing.
String amountText(int? amount) => amount == null || amount == 0
    ? ''
    : formatRupiah(amount.abs()).replaceFirst('Rp', '');

/// The boxes of an edit sheet, with [note] under them.
class EditFields extends StatelessWidget {
  const EditFields({super.key, required this.children, this.note});

  final List<Widget> children;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        FormCell(
          children: [
            for (final child in children)
              Padding(padding: const EdgeInsets.all(12), child: child),
          ],
        ),
        if (note case final note?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              note,
              style: AppTypography.caption.copyWith(
                color: AppColors.of(context).ink2,
              ),
            ),
          ),
      ],
    );
  }
}
