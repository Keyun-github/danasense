import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/rupiah_field.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';

/// What is typed in one line of the form.
class LineInput {
  LineInput([TransactionLine? initial, CategoryType? type])
    : amount = TextEditingController(
        text: initial == null
            ? null
            : formatRupiah(initial.amount).replaceFirst('Rp', ''),
      ),
      description = TextEditingController(text: initial?.description) {
    if (initial != null && type != null) {
      _categoryIds[type] = initial.categoryId;
    }
  }

  final TextEditingController amount;
  final TextEditingController description;

  /// One choice per type, so switching tabs and back does not lose it.
  final Map<CategoryType, String> _categoryIds = {};

  String? categoryFor(CategoryType? type) => _categoryIds[type];
  void choose(CategoryType type, String id) => _categoryIds[type] = id;

  LineDraft draftFor(CategoryType? type) => LineDraft(
    categoryId: categoryFor(type),
    amount: parseRupiah(amount.text),
    description: description.text,
  );

  void dispose() {
    amount.dispose();
    description.dispose();
  }
}

/// Edits one line, in place inside a form cell (spec §8.6): the description
/// and the amount on top, each in a box of its own (under each other at large
/// text sizes), the category below. Key it by its [line], so that removing another line does not move
/// text between them.
class LineEditor extends StatelessWidget {
  const LineEditor({
    super.key,
    required this.line,
    required this.index,
    required this.type,
    required this.categories,
    required this.iconFor,
    required this.onChanged,
    required this.onRemove,
  });

  final LineInput line;
  final int index;
  final CategoryType type;
  final List<Choice<String>> categories;

  /// The small icon in front of the chosen category; null when none is.
  final Widget Function(String? categoryId) iconFor;
  final VoidCallback onChanged;

  /// Null while this is the only line.
  final VoidCallback? onRemove;

  /// Room for "Rp1.250.000.000" at the normal text size.
  static const _amountWidth = 140.0;
  static const _minDescriptionWidth = 88.0;
  static const _gap = 8.0;

  Widget _descriptionField() => FieldBox(
    child: TextField(
      key: Key('line-description-$index'),
      controller: line.description,
      maxLength: 80,
      textCapitalization: TextCapitalization.sentences,
      style: AppTypography.body,
      decoration:
          cellFieldDecoration(
            hintText: 'Opsional',
            isDense: true,
            contentPadding: fieldBoxPadding,
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ).copyWith(
            // Screen readers skip the hint, so the label says it for them.
            label: const Text(
              'Deskripsi',
              semanticsLabel: 'Deskripsi (opsional)',
            ),
            counterText: '',
          ),
    ),
  );

  Widget _amountField() => FieldBox(
    child: RupiahField(
      key: Key('line-amount-$index'),
      controller: line.amount,
      label: 'Jumlah',
      borderless: true,
      onChanged: (_) => onChanged(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    // Like the picker: a category that is not among the choices is none.
    final chosen = line.categoryFor(type);
    final categoryId = categories.any((choice) => choice.value == chosen)
        ? chosen
        : null;
    final textSize = AppTypography.body.fontSize!;
    final scale = MediaQuery.textScalerOf(context).scale(textSize) / textSize;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final full = constraints.maxWidth;
                final inset = fieldBoxPadding.horizontal;
                final amountWidth = scale * _amountWidth + inset;
                final beside = full - _gap - amountWidth;
                // Large text: the amount takes a row of its own rather than
                // hide digits or leave the description no room.
                final stacked = beside < scale * _minDescriptionWidth + inset;
                // One Wrap for both, so a new text size moves the fields
                // without losing the focus.
                return Wrap(
                  spacing: _gap,
                  runSpacing: _gap,
                  children: [
                    SizedBox(
                      width: stacked ? full : beside,
                      child: _descriptionField(),
                    ),
                    SizedBox(
                      width: stacked ? full : amountWidth,
                      child: _amountField(),
                    ),
                  ],
                );
              },
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ChoiceField<String>(
                    key: Key('line-category-$index'),
                    label: 'Kategori',
                    value: categoryId,
                    choices: categories,
                    compact: true,
                    leading: iconFor(categoryId),
                    onChanged: (id) {
                      line.choose(type, id);
                      onChanged();
                    },
                  ),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  key: Key('line-remove-$index'),
                  tooltip: 'Hapus baris',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: onRemove,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
