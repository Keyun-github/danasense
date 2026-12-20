import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/rupiah_field.dart';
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

/// Edits one line. Key it by its [line], so that removing another line does
/// not move text between them.
class LineEditor extends StatelessWidget {
  const LineEditor({
    super.key,
    required this.line,
    required this.index,
    required this.type,
    required this.categories,
    required this.onChanged,
    required this.onRemove,
  });

  final LineInput line;
  final int index;
  final CategoryType type;
  final List<Choice<String>> categories;
  final VoidCallback onChanged;

  /// Null while this is the only line.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              children: [
                Expanded(
                  child: ChoiceField<String>(
                    key: Key('line-category-$index'),
                    label: 'Kategori',
                    value: line.categoryFor(type),
                    choices: categories,
                    onChanged: (id) {
                      line.choose(type, id);
                      onChanged();
                    },
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    key: Key('line-remove-$index'),
                    tooltip: 'Hapus baris',
                    icon: const Icon(Icons.close),
                    onPressed: onRemove,
                  ),
              ],
            ),
            RupiahField(
              key: Key('line-amount-$index'),
              controller: line.amount,
              label: 'Jumlah',
              onChanged: (_) => onChanged(),
            ),
            TextField(
              key: Key('line-description-$index'),
              controller: line.description,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (opsional)',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
