import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/big_amount.dart';
import '../../../core/widgets/warning_note.dart';

// What "Periksa struk" and "Periksa bukti" share.

/// What the user paid, large. A tap changes it.
class TotalButton extends StatelessWidget {
  const TotalButton({
    super.key,
    required this.label,
    required this.total,
    required this.onTap,
  });

  /// For a screen reader.
  final String label;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      button: true,
      label: label,
      value: formatRupiah(total),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              Flexible(
                child: BigAmount(
                  total,
                  style: AppTypography.heroAmount,
                  color: colors.ink,
                  currencyStyle: AppTypography.heroCurrency,
                  currencyColor: colors.ink2,
                  alignment: Alignment.center,
                ),
              ),
              Icon(Icons.edit_outlined, size: 20, color: colors.ink2),
            ],
          ),
        ),
      ),
    );
  }
}

/// Something the user should check.
class ReviewMark extends StatelessWidget {
  const ReviewMark(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Align(child: WarningNote(text)),
  );
}

/// Why saving failed.
class ReviewError extends StatelessWidget {
  const ReviewError(this.text, {super.key, required this.textKey});

  final String text;
  final Key textKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        key: textKey,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.of(context).danger),
      ),
    ),
  );
}

/// A row of a form cell: [label], then [value] beside it, or under it when
/// there is no room. With [onTap] it opens something and shows a chevron.
class ReviewRow extends StatelessWidget {
  const ReviewRow({super.key, required this.label, this.value, this.onTap});

  final String label;
  final Widget? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                spacing: 4,
                children: [
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      children: [
                        Text(
                          label,
                          style: AppTypography.formLabel.copyWith(
                            color: colors.ink,
                          ),
                        ),
                        ?value,
                      ],
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: colors.ink3,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
