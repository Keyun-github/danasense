import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/edit_sheet.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/signed_rupiah_field.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../categories/domain/category.dart';
import '../../transactions/presentation/form_parts.dart';
import '../domain/quantity.dart';
import '../domain/receipt_draft.dart';
import '../domain/scan_result.dart';

/// What the user did in the sheet of an item.
sealed class ItemEdit {
  const ItemEdit();
}

class ItemSaved extends ItemEdit {
  const ItemSaved(this.item);

  final ReceiptItem item;
}

class ItemDeleted extends ItemEdit {
  const ItemDeleted();
}

/// "Ubah barang", or "Tambah barang" without an [item]: the new one gets
/// [key]. Null when closed without "Selesai".
Future<ItemEdit?> editItem(
  BuildContext context, {
  ReceiptItem? item,
  required int key,
  required List<Category> categories,
}) => openEditSheet(
  context,
  _ItemSheet(item: item, itemKey: key, categories: categories),
);

class _ItemSheet extends StatefulWidget {
  const _ItemSheet({
    required this.item,
    required this.itemKey,
    required this.categories,
  });

  final ReceiptItem? item;
  final int itemKey;

  /// Archived and income ones included; they are not offered.
  final List<Category> categories;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late final _name = TextEditingController(text: widget.item?.name);
  late final _quantity = TextEditingController(
    text: formatQuantity(widget.item?.quantity ?? kOneUnit),
  );
  late final _price = TextEditingController(
    text: amountText(widget.item?.amount),
  );
  late bool _negative = (widget.item?.amount ?? 0) < 0;
  late String? _categoryId = widget.item?.categoryId;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  /// Null while a field cannot be used.
  ReceiptItem? get _result {
    final name = _name.text.trim();
    final quantity = parseQuantity(_quantity.text);
    if (name.isEmpty || quantity == null) return null;
    final price = parseRupiah(_price.text) ?? 0;
    return ReceiptItem(
      key: widget.itemKey,
      name: name,
      quantity: quantity,
      unitPrice: widget.item?.unitPrice,
      amount: _negative ? -price : price,
      categoryId: _categoryId,
    );
  }

  // Reads the fields again: they can be newer than the last build.
  void _finish() {
    if (_result case final item?) Navigator.pop(context, ItemSaved(item));
  }

  @override
  Widget build(BuildContext context) {
    return SheetPage(
      title: widget.item == null ? 'Tambah barang' : 'Ubah barang',
      saveLabel: 'Selesai',
      onSave: _result == null ? null : _finish,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          EditFields(
            note:
                'Harga adalah total untuk barang ini seperti di struk, bukan '
                'harga satuan.',
            children: [
              FieldBox(
                child: TextField(
                  key: const Key('item-name'),
                  controller: _name,
                  maxLength: kMaxNameLength,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppTypography.body,
                  decoration: _boxed('Nama').copyWith(counterText: ''),
                  onChanged: (_) => _refresh(),
                ),
              ),
              FieldBox(
                child: TextField(
                  key: const Key('item-quantity'),
                  controller: _quantity,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: AppTypography.money(AppTypography.body),
                  decoration: _boxed('Jumlah').copyWith(
                    errorText: parseQuantity(_quantity.text) == null
                        ? 'Isi angka, misalnya 2 atau 0,375.'
                        : null,
                    errorMaxLines: 3,
                  ),
                  onChanged: (_) => _refresh(),
                ),
              ),
              SignedRupiahField(
                key: const Key('item-price'),
                controller: _price,
                label: 'Harga',
                negative: _negative,
                onChanged: (negative) => setState(() => _negative = negative),
              ),
            ],
          ),
          FormCell(
            children: [
              ChoiceField<String>(
                key: const Key('item-category'),
                label: 'Kategori',
                value: _categoryId,
                choices: categoryChoices(
                  widget.categories,
                  CategoryType.expense,
                ),
                onChanged: (id) => setState(() => _categoryId = id),
              ),
            ],
          ),
          if (widget.item != null)
            Align(
              child: TextButton.icon(
                onPressed: () => Navigator.pop(context, const ItemDeleted()),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.of(context).danger,
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Hapus barang'),
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _boxed(String label) => cellFieldDecoration(
    labelText: label,
    isDense: true,
    contentPadding: fieldBoxPadding,
    floatingLabelBehavior: FloatingLabelBehavior.always,
  );
}
