import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/big_amount.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/date_time_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../../core/widgets/trailing_amount.dart';
import '../../../core/widgets/warning_note.dart';
import '../../categories/domain/category.dart';
import '../../transactions/presentation/form_parts.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/receipt_draft.dart';
import 'receipt_amount_sheets.dart';
import 'receipt_item_sheet.dart';
import 'receipt_photo_view.dart';

/// "Periksa struk" (spec §7.2): shows what the AI read, lets the user correct
/// all of it and give the items their categories. After a successful [onSubmit]
/// it stays disabled, because its screen is about to close.
class ReceiptReview extends StatefulWidget {
  const ReceiptReview({
    super.key,
    required this.initial,
    required this.photo,
    required this.wallets,
    required this.categories,
    required this.now,
    required this.onSubmit,
    this.pickDateTime,
  });

  final ReceiptDraft initial;
  final Uint8List photo;

  /// Archived ones included.
  final List<Wallet> wallets;
  final List<Category> categories;

  final DateTime Function() now;

  /// May throw [AppFailure].
  final Future<void> Function(ReceiptDraft receipt) onSubmit;

  /// Defaults to a date picker followed by a time picker.
  final DateTimePicker? pickDateTime;

  @override
  State<ReceiptReview> createState() => _ReceiptReviewState();
}

class _ReceiptReviewState extends State<ReceiptReview> {
  late ReceiptDraft _receipt = widget.initial;
  late final _merchant = TextEditingController(text: _receipt.merchant);
  late final _note = TextEditingController(text: _receipt.note);

  /// Keys of the items whose circle is on.
  final _picked = <int>{};

  bool _submitted = false;
  String? _error;
  final _errorKey = GlobalKey();

  @override
  void dispose() {
    _merchant.dispose();
    _note.dispose();
    super.dispose();
  }

  void _change(ReceiptDraft receipt) => setState(() => _receipt = receipt);

  Future<void> _editTotal() async {
    final total = await editTotal(context, _receipt.total);
    if (!mounted) return;
    final receipt = _receipt.checked(Doubt.total);
    _change(total == null ? receipt : receipt.copyWith(total: total));
  }

  Future<void> _editExtras() async {
    final extras = await editExtras(context, (
      tax: _receipt.tax,
      service: _receipt.service,
      discount: _receipt.discount,
      rounding: _receipt.rounding,
    ));
    if (!mounted || extras == null) return;
    _change(
      _receipt.copyWith(
        tax: extras.tax,
        service: extras.service,
        discount: extras.discount,
        rounding: extras.rounding,
      ),
    );
  }

  /// Without an [item] a new one is made.
  Future<void> _editItem([ReceiptItem? item]) async {
    final key = item?.key ?? _receipt.nextKey;
    final edit = await editItem(
      context,
      item: item,
      key: key,
      categories: widget.categories,
    );
    if (!mounted) return;
    switch (edit) {
      case ItemSaved(:final item):
        _change(_receipt.checked(Doubt.items).putItem(item));
      case ItemDeleted():
        // A new item can get this key.
        _picked.remove(key);
        _change(_receipt.checked(Doubt.items).removeItem(key));
      case null:
        // Looking at an item is enough to check it.
        if (item != null) _change(_receipt.itemChecked(key));
    }
  }

  Future<void> _submit() async {
    // A second tap can arrive before the disabled button is drawn.
    if (_submitted) return;
    // What is typed from now on would not be saved.
    FocusManager.instance.primaryFocus?.unfocus();
    final receipt = _receipt;
    setState(() {
      _submitted = true;
      _error = null;
    });
    try {
      await widget.onSubmit(receipt);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _submitted = false;
        _error = failure.message;
      });
      revealAfterBuild(_errorKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final receipt = _receipt;
    final open = [
      for (final item in receipt.items)
        if (item.needsCategory) item.key,
    ];
    // An item that was removed or became free is not picked any more.
    final picked = _picked.intersection(open.toSet());

    return SheetPage(
      title: 'Periksa struk',
      onSave: receipt.problem == null && !_submitted ? _submit : null,
      bottomBar: AbsorbPointer(
        absorbing: _submitted,
        child: _CategoryBar(
          picked: picked.length,
          choices: open.isEmpty
              ? const []
              : categoryChoices(widget.categories, CategoryType.expense),
          onChosen: (id) {
            // The receipt can be newer than the menu: the keyboard corrects a
            // name when the menu opens.
            _change(_receipt.withCategory(picked, id));
            _picked.clear();
          },
        ),
      ),
      body: AbsorbPointer(
        absorbing: _submitted,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TotalButton(total: receipt.total ?? 0, onTap: _editTotal),
            if (_error case final error?) _errorText(error),
            _Status(receipt),
            ..._acceptButton(receipt),
            if (receipt.doubts.contains(Doubt.total))
              const _Mark('Periksa total. AI kurang yakin.'),
            if (receipt.possibleDuplicate)
              const _Mark('Struk ini mungkin sudah dicatat.'),
            Align(
              child: TextButton.icon(
                onPressed: () => showReceiptPhoto(context, widget.photo),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Lihat foto struk'),
              ),
            ),
            const SizedBox(height: 8),
            FormCell(children: _aboutFields(receipt)),
            if (receipt.doubts.contains(Doubt.date))
              const _Mark('Periksa tanggal. AI kurang yakin.'),
            // Directly under the date and wallet cell: it is about them.
            BalanceNotice([
              for (final wallet in widget.wallets)
                if (wallet.id == receipt.walletId &&
                    receipt.occurredAt.isBefore(wallet.openingBalanceAt))
                  wallet,
            ]),
            ..._itemFields(receipt, picked),
            const SizedBox(height: 16),
            FormCell(children: _extraRows(receipt)),
            const SizedBox(height: 24),
            FormCell(
              children: [
                TextField(
                  controller: _note,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: cellTextDecoration('Catatan (opsional)'),
                  onChanged: (text) => _change(_receipt.copyWith(note: text)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorText(String error) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(
      key: _errorKey,
      liveRegion: true,
      child: Text(
        error,
        key: const Key('receipt-error'),
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.of(context).danger),
      ),
    ),
  );

  List<Widget> _acceptButton(ReceiptDraft receipt) {
    final accepted = receipt.status == ReceiptStatus.accepted;
    if (!accepted && receipt.status != ReceiptStatus.differs) return const [];
    final label = accepted
        ? 'Batalkan'
        : 'Pakai total ${formatRupiah(receipt.total!)}';
    return [
      const SizedBox(height: 8),
      Align(
        child: OutlinedButton(
          onPressed: () => _change(
            accepted ? _receipt.undoAccept() : _receipt.acceptTotal(),
          ),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        ),
      ),
    ];
  }

  List<Widget> _aboutFields(ReceiptDraft receipt) {
    final now = widget.now();
    return [
      TextField(
        controller: _merchant,
        maxLength: kMaxNameLength,
        textCapitalization: TextCapitalization.words,
        decoration: cellTextDecoration('Toko / penerima (opsional)'),
        onChanged: (text) => _change(_receipt.copyWith(merchant: text)),
      ),
      DateTimeField(
        key: const Key('receipt-date'),
        label: 'Tanggal',
        value: receipt.occurredAt,
        // Later dates are allowed, but a mistyped decade is not.
        lastDate: DateTime(now.year + 1, now.month, now.day),
        onChanged: (picked) => _change(_receipt.copyWith(occurredAt: picked)),
        onClosed: () => _change(_receipt.checked(Doubt.date)),
        pick: widget.pickDateTime,
      ),
      ChoiceField<String>(
        key: const Key('receipt-wallet'),
        label: 'Dompet',
        value: receipt.walletId,
        choices: walletChoices(widget.wallets),
        onChanged: (id) => _change(_receipt.copyWith(walletId: id)),
      ),
    ];
  }

  List<Widget> _itemFields(ReceiptDraft receipt, Set<int> picked) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
      child: Text(
        'Barang (${receipt.items.length})',
        style: AppTypography.group.copyWith(color: AppColors.of(context).ink),
      ),
    ),
    if (receipt.doubts.contains(Doubt.items))
      const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: _Mark('Periksa daftar barang. AI kurang yakin.'),
      ),
    if (receipt.items.isNotEmpty)
      FormCell(
        children: [
          for (final item in receipt.items)
            _ItemRow(
              key: ValueKey(item.key),
              item: item,
              category: widget.categories
                  .where((category) => category.id == item.categoryId)
                  .firstOrNull,
              picked: picked.contains(item.key),
              onPick: () => setState(() {
                if (!_picked.remove(item.key)) _picked.add(item.key);
              }),
              onTap: () => _editItem(item),
            ),
        ],
      ),
    const SizedBox(height: 4),
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: _editItem,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah barang'),
      ),
    ),
  ];

  List<Widget> _extraRows(ReceiptDraft receipt) => [
    if (!receipt.hasExtras)
      _ExtraRow(label: 'Pajak & diskon: tidak ada', onTap: _editExtras),
    for (final (label, amount) in [
      ('Pajak', receipt.tax),
      ('Service', receipt.service),
      ('Diskon', -receipt.discount),
      ('Pembulatan', receipt.rounding),
    ])
      if (amount != 0)
        _ExtraRow(label: label, amount: amount, onTap: _editExtras),
  ];
}

/// What the user paid, large. A tap changes it.
class _TotalButton extends StatelessWidget {
  const _TotalButton({required this.total, required this.onTap});

  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      key: const Key('receipt-total'),
      container: true,
      button: true,
      label: 'Total',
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

/// Whether the numbers add up, and right under it anything else that still
/// locks "Simpan".
class _Status extends StatelessWidget {
  const _Status(this.receipt);

  final ReceiptDraft receipt;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final problem = receipt.problem;
    final (icon, text, color) = switch (receipt.status) {
      ReceiptStatus.noTotal => (null, null, colors.ink2),
      ReceiptStatus.matches => (
        Icons.check_circle_outline_rounded,
        'Cocok dengan struk',
        colors.income,
      ),
      // The problem itself says how much is missing.
      ReceiptStatus.differs => (
        Icons.error_outline_rounded,
        problem,
        colors.danger,
      ),
      ReceiptStatus.accepted => (
        Icons.check_circle_outline_rounded,
        'Selisih ${formatRupiah(receipt.difference.abs())} dibagi ke tiap '
            'barang',
        colors.ink,
      ),
    };
    return Semantics(
      key: const Key('receipt-status'),
      container: true,
      liveRegion: true,
      child: Column(
        spacing: 4,
        children: [
          if (text != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Icon(icon, size: 20, color: color),
                Flexible(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(color: color),
                  ),
                ),
              ],
            ),
          if (problem != null && problem != text)
            Text(
              problem,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: colors.ink2),
            ),
        ],
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Align(child: WarningNote(text)),
  );
}

/// One item: a circle to pick it, then its name, quantity, category and price.
/// A tap beside the circle opens it.
class _ItemRow extends StatelessWidget {
  const _ItemRow({
    super.key,
    required this.item,
    required this.category,
    required this.picked,
    required this.onPick,
    required this.onTap,
  });

  final ReceiptItem item;
  final Category? category;
  final bool picked;
  final VoidCallback onPick;
  final VoidCallback onTap;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (item.needsCategory) _circle(context) else const SizedBox(width: 48),
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              key: Key('item-${item.key}'),
              button: true,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: 10,
                      end: 16,
                      bottom: 10,
                    ),
                    child: _content(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _circle(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      key: Key('item-pick-${item.key}'),
      container: true,
      checked: picked,
      label: 'Pilih ${item.name}',
      onTap: onPick,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onPick,
        child: SizedBox.square(
          dimension: 48,
          child: Icon(
            picked
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 24,
            color: picked ? colors.ink : colors.ink2,
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final colors = AppColors.of(context);
    final caption = AppTypography.caption.copyWith(color: colors.ink2);
    final amount = formatRupiah(item.amount);
    final quantity = item.quantityLabel;
    final categoryName = item.needsCategory
        ? category?.name ?? 'Belum ada kategori'
        : null;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Where a word would break inside, the price goes under the name
        // instead of beside it.
        final beside =
            constraints.maxWidth -
            _gap -
            TrailingAmount.widthOf(context, amount);
        final needed = [
          widestWord(context, item.name, AppTypography.rowTitle),
          for (final text in [?quantity, ?categoryName])
            widestWord(context, text, caption),
        ].reduce(math.max);
        final stacked = beside < needed;
        return Row(
          spacing: _gap,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.name,
                        style: AppTypography.rowTitle.copyWith(
                          color: colors.ink,
                        ),
                      ),
                      if (quantity != null) Text(quantity, style: caption),
                    ],
                  ),
                  if (stacked)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        amount,
                        maxLines: 1,
                        style: TrailingAmount.styleOf(context),
                      ),
                    ),
                  if (categoryName != null)
                    Text(
                      categoryName,
                      style: category == null
                          ? caption
                          : caption.copyWith(color: colors.ink),
                    ),
                  if (item.doubtful)
                    const WarningNote('Jumlah × harga tidak cocok.'),
                ],
              ),
            ),
            if (!stacked) TrailingAmount(amount),
          ],
        );
      },
    );
  }
}

/// Tax, service, discount or rounding. A tap opens all four.
class _ExtraRow extends StatelessWidget {
  const _ExtraRow({required this.label, this.amount, required this.onTap});

  final String label;
  final int? amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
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
                    // The amount moves under the label when there is no room.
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
                        if (amount case final amount?)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatRupiah(amount),
                              maxLines: 1,
                              style: AppTypography.money(
                                AppTypography.formValue,
                              ).copyWith(color: colors.ink2),
                            ),
                          ),
                      ],
                    ),
                  ),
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

/// Gives a category to the [picked] items, or to all of them when none is.
class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.picked,
    required this.choices,
    required this.onChosen,
  });

  final int picked;

  /// Empty when no item needs a category.
  final List<Choice<String>> choices;
  final ValueChanged<String> onChosen;

  Widget _button(String label) => Builder(
    builder: (context) => FilledButton(
      onPressed: choices.isEmpty
          ? null
          : () async {
              final id = await showChoiceMenu<String>(
                context,
                choices: choices,
                value: null,
              );
              if (id != null) onChosen(id);
            },
      child: Text(label, textAlign: TextAlign.center),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (picked == 0) {
      return SizedBox(
        width: double.infinity,
        child: _button('Kategori untuk semua barang'),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [
          Text(
            '$picked barang dipilih',
            style: AppTypography.body.copyWith(
              color: AppColors.of(context).ink,
            ),
          ),
          _button('Pilih kategori'),
        ],
      ),
    );
  }
}
