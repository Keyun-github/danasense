import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/edit_sheet.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/rupiah_field.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../categories/domain/category.dart';
import '../../transactions/presentation/form_parts.dart';

/// What the bank charged for a transfer; an amount of 0 is no fee.
typedef AdminFee = ({int amount, String? categoryId});

/// Asks for the admin fee. Null when closed without "Selesai".
Future<AdminFee?> editFee(
  BuildContext context,
  AdminFee fee,
  List<Category> categories,
) => openEditSheet(context, _FeeSheet(fee, categories));

/// Asks for the reference number. Null when closed without "Selesai".
Future<String?> editReference(BuildContext context, String reference) =>
    openEditSheet(context, _ReferenceSheet(reference));

class _FeeSheet extends StatefulWidget {
  const _FeeSheet(this.fee, this.categories);

  final AdminFee fee;

  /// Archived and income ones included; they are not offered.
  final List<Category> categories;

  @override
  State<_FeeSheet> createState() => _FeeSheetState();
}

class _FeeSheetState extends State<_FeeSheet> {
  late final _amount = TextEditingController(
    text: amountText(widget.fee.amount),
  );
  late String? _categoryId = widget.fee.categoryId;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _finish() {
    final AdminFee fee = (
      amount: parseRupiah(_amount.text) ?? 0,
      categoryId: _categoryId,
    );
    Navigator.pop(context, fee);
  }

  @override
  Widget build(BuildContext context) {
    return SheetPage(
      title: 'Biaya admin',
      saveLabel: 'Selesai',
      onSave: _finish,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          EditFields(
            note:
                'Dicatat sebagai pengeluaran terpisah. Kosongkan kalau '
                'tidak ada.',
            children: [
              FieldBox(
                child: RupiahField(
                  key: const Key('fee-field'),
                  controller: _amount,
                  label: 'Jumlah',
                  borderless: true,
                ),
              ),
            ],
          ),
          FormCell(
            children: [
              ChoiceField<String>(
                key: const Key('fee-category'),
                label: 'Kategori',
                value: _categoryId,
                placeholder: 'Pilih kategori',
                choices: categoryChoices(
                  widget.categories,
                  CategoryType.expense,
                ),
                onChanged: (id) => setState(() => _categoryId = id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReferenceSheet extends StatefulWidget {
  const _ReferenceSheet(this.reference);

  final String reference;

  @override
  State<_ReferenceSheet> createState() => _ReferenceSheetState();
}

class _ReferenceSheetState extends State<_ReferenceSheet> {
  late final _reference = TextEditingController(text: widget.reference);

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetPage(
      title: 'No. referensi',
      saveLabel: 'Selesai',
      onSave: () => Navigator.pop(context, _reference.text.trim()),
      body: EditFields(
        note: 'Dipakai untuk mengenali bukti yang sama. Boleh dikosongkan.',
        children: [
          FieldBox(
            child: TextField(
              key: const Key('reference-field'),
              controller: _reference,
              // Long numbers stay visible in full.
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.text,
              autocorrect: false,
              enableSuggestions: false,
              style: AppTypography.money(AppTypography.body),
              decoration: cellFieldDecoration(
                labelText: 'No. referensi',
                isDense: true,
                contentPadding: fieldBoxPadding,
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
