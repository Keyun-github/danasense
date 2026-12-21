import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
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
/// and the amount on top, the category below. Key it by its [line], so that
/// removing another line does not move text between them.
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

  @override
  Widget build(BuildContext context) {
    // Like the picker: a category that is not among the choices is none.
    final chosen = line.categoryFor(type);
    final categoryId = categories.any((choice) => choice.value == chosen)
        ? chosen
        : null;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: Key('line-description-$index'),
                  controller: line.description,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: cellFieldDecoration(
                    hintText: 'Deskripsi (opsional)',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ).copyWith(counterText: ''),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 140,
                child: RupiahField(
                  key: Key('line-amount-$index'),
                  controller: line.amount,
                  label: 'Jumlah',
                  borderless: true,
                  textAlign: TextAlign.end,
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: 12),
            ],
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
