import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/big_amount.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/date_time_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/rupiah_field.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../../core/widgets/solid/pill_segmented.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_style.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';
import '../domain/transaction_options.dart';
import 'line_editor.dart';

/// Records or edits a transaction, as a sheet page with "Simpan" in its header
/// (spec §8.6). After a successful [onSubmit] the form stays disabled, because
/// its screen is about to close.
class TransactionForm extends StatefulWidget {
  const TransactionForm({
    super.key,
    required this.title,
    this.actions = const [],
    this.busy = false,
    this.initial,
    required this.wallets,
    required this.categories,
    required this.now,
    required this.onSubmit,
    required this.onCreateWallet,
    required this.onCreateCategory,
    this.pickDateTime,
  });

  final String title;

  /// Shown in the header before "Simpan".
  final List<Widget> actions;

  /// A save or delete is running: nothing can be changed or saved.
  final bool busy;

  /// The transaction being edited. Its type cannot be changed.
  final Transaction? initial;

  /// Archived ones included.
  final List<Wallet> wallets;
  final List<Category> categories;

  final DateTime Function() now;

  /// May throw [AppFailure].
  final Future<void> Function(TransactionDraft draft) onSubmit;

  /// Called when there is nothing to choose from. What was typed stays.
  final VoidCallback onCreateWallet;
  final void Function(CategoryType type) onCreateCategory;

  /// Defaults to a date picker followed by a time picker.
  final DateTimePicker? pickDateTime;

  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  late TransactionType _type = widget.initial?.type ?? TransactionType.expense;
  late String? _walletId =
      widget.initial?.walletId ?? walletOptions(widget.wallets).firstOrNull?.id;
  late String? _toWalletId = widget.initial?.toWalletId;
  late DateTime _occurredAt =
      widget.initial?.occurredAt ?? truncateToMinute(widget.now());
  late final _lines = [
    for (final line in widget.initial?.lines ?? const <TransactionLine>[])
      LineInput(line, _type.categoryType),
  ];
  late final _transferAmount = TextEditingController(
    text: widget.initial?.type == TransactionType.transfer
        ? formatRupiah(widget.initial!.totalAmount).replaceFirst('Rp', '')
        : null,
  );
  late final _merchant = TextEditingController(
    text: widget.initial?.merchantOrParty,
  );
  late final _note = TextEditingController(text: widget.initial?.note);

  /// Archived categories may stay on the transaction that already has them.
  late final _keptCategoryIds = {
    for (final line in widget.initial?.lines ?? const <TransactionLine>[])
      line.categoryId,
  };

  bool _submitted = false;
  String? _error;
  final _errorKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (_lines.isEmpty) _lines.add(LineInput());
  }

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    _transferAmount.dispose();
    _merchant.dispose();
    _note.dispose();
    super.dispose();
  }

  TransactionDraft get _draft => TransactionDraft(
    type: _type,
    walletId: _walletId,
    toWalletId: _toWalletId,
    occurredAt: _occurredAt,
    transferAmount: parseRupiah(_transferAmount.text),
    lines: [for (final line in _lines) line.draftFor(_type.categoryType)],
    merchant: _merchant.text.trim(),
    note: _note.text.trim(),
  );

  void _refresh() => setState(() {});

  void _removeLine(LineInput line) {
    setState(() => _lines.remove(line));
    // Its fields still use the controllers until the next frame is drawn.
    WidgetsBinding.instance.addPostFrameCallback((_) => line.dispose());
  }

  Future<void> _submit() async {
    // A second tap can arrive before the disabled button is drawn.
    if (_submitted) return;
    final draft = _draft;
    setState(() {
      _submitted = true;
      _error = null;
    });
    try {
      await widget.onSubmit(draft);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _submitted = false;
        _error = failure.message;
      });
      revealAfterBuild(_errorKey);
    }
  }

  List<Choice<String>> _walletChoices({String? keepId, String? exceptId}) => [
    for (final wallet in walletOptions(
      widget.wallets,
      keepId: keepId,
      exceptId: exceptId,
    ))
      Choice(
        wallet.id,
        wallet.archived ? '${wallet.name} (diarsipkan)' : wallet.name,
        trailing: ' · ${formatRupiah(wallet.balance)}',
      ),
  ];

  List<Choice<String>> _categoryChoices(CategoryType type) => [
    for (final row in categoryOptions(
      widget.categories,
      type,
      keepIds: _keptCategoryIds,
    ))
      Choice(
        row.category.id,
        row.category.archived
            ? '${row.category.name} (diarsipkan)'
            : row.category.name,
        depth: row.depth,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final problem = draft.problem;
    final colors = AppColors.of(context);
    final categoryType = _type.categoryType;

    return SheetPage(
      title: widget.title,
      actions: widget.actions,
      onSave: problem == null && !_submitted && !widget.busy ? _submit : null,
      body: AbsorbPointer(
        absorbing: widget.busy,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.initial == null) ...[
              PillSegmented<TransactionType>(
                segments: [
                  for (final type in TransactionType.values)
                    ButtonSegment(
                      value: type,
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(type.label),
                      ),
                    ),
                ],
                selected: _type,
                onChanged: (type) => setState(() => _type = type),
              ),
              const SizedBox(height: 20),
            ],
            ..._bigNumber(draft, problem, colors),
            const SizedBox(height: 20),
            FormCell(
              children: categoryType == null
                  ? _transferFields()
                  : [_walletField('Dompet'), _dateField()],
            ),
            ..._balanceNotice(draft, colors),
            if (categoryType != null) ..._lineFields(categoryType, colors),
            const SizedBox(height: 24),
            FormCell(
              children: [
                TextField(
                  controller: _note,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _cellText('Catatan (opsional)'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// A labelled text field that fills a form cell row.
  InputDecoration _cellText(String label) => cellFieldDecoration(
    labelText: label,
    contentPadding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
  ).copyWith(counterText: '');

  /// The amount to be recorded, and right under it the messages that explain
  /// a disabled "Simpan" (spec §7 item 9).
  List<Widget> _bigNumber(
    TransactionDraft draft,
    String? problem,
    AppColors colors,
  ) => [
    Text(
      _type == TransactionType.transfer ? 'Jumlah' : 'Total',
      textAlign: TextAlign.center,
      style: AppTypography.smallLabel.copyWith(color: colors.ink2),
    ),
    const SizedBox(height: 2),
    BigAmount(
      draft.total,
      textKey: const Key('tx-total'),
      style: AppTypography.heroAmount,
      color: colors.ink,
      currencyStyle: AppTypography.heroCurrency,
      currencyColor: colors.ink2,
      alignment: Alignment.center,
    ),
    if (_error != null)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
          key: _errorKey,
          liveRegion: true,
          child: Text(
            _error!,
            key: const Key('tx-form-error'),
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.danger),
          ),
        ),
      ),
    if (problem != null)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          problem,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.ink2),
        ),
      ),
  ];

  Widget _walletField(String label) => ChoiceField<String>(
    key: const Key('tx-wallet'),
    label: label,
    value: _walletId,
    choices: _walletChoices(keepId: widget.initial?.walletId),
    onChanged: (id) => setState(() {
      _walletId = id;
      if (_toWalletId == id) _toWalletId = null;
    }),
  );

  Widget _dateField() {
    final now = widget.now();
    return DateTimeField(
      key: const Key('tx-date'),
      label: 'Tanggal',
      value: _occurredAt,
      // Later dates are allowed, but a mistyped decade is not.
      lastDate: DateTime(now.year + 1, now.month, now.day),
      onChanged: (picked) => setState(() => _occurredAt = picked),
      pick: widget.pickDateTime,
    );
  }

  List<Widget> _transferFields() {
    final destinations = _walletChoices(
      keepId: widget.initial?.toWalletId,
      exceptId: _walletId,
    );
    return [
      _walletField('Dari dompet'),
      if (destinations.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: _NothingToChoose(
            message: 'Pindah dana butuh minimal dua dompet aktif.',
            action: 'Buat dompet',
            onPressed: widget.onCreateWallet,
          ),
        )
      else
        ChoiceField<String>(
          key: const Key('tx-to-wallet'),
          label: 'Ke dompet',
          value: _toWalletId,
          choices: destinations,
          onChanged: (id) => setState(() => _toWalletId = id),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 4),
        child: RupiahField(
          key: const Key('tx-transfer-amount'),
          controller: _transferAmount,
          label: 'Jumlah',
          onChanged: (_) => _refresh(),
        ),
      ),
      _dateField(),
    ];
  }

  List<Widget> _lineFields(CategoryType type, AppColors colors) {
    final choices = _categoryChoices(type);
    return [
      const SizedBox(height: 16),
      FormCell(
        children: [
          TextField(
            controller: _merchant,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
            decoration: _cellText(
              type == CategoryType.expense
                  ? 'Toko / penerima (opsional)'
                  : 'Dari siapa (opsional)',
            ),
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
        child: Text(
          'Rincian',
          style: AppTypography.group.copyWith(color: colors.ink),
        ),
      ),
      if (choices.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: _NothingToChoose(
            message: 'Belum ada kategori ${type.label.toLowerCase()}.',
            action: 'Buat kategori',
            onPressed: () => widget.onCreateCategory(type),
          ),
        ),
      FormCell(
        children: [
          for (final (index, line) in _lines.indexed)
            LineEditor(
              key: ObjectKey(line),
              line: line,
              index: index,
              type: type,
              categories: choices,
              iconFor: (id) => _categoryIcon(id, colors),
              onChanged: _refresh,
              onRemove: _lines.length > 1 ? () => _removeLine(line) : null,
            ),
        ],
      ),
      const SizedBox(height: 4),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => setState(() => _lines.add(LineInput())),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Tambah baris'),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          'Total dihitung dari jumlah semua baris.',
          style: AppTypography.caption.copyWith(color: colors.ink2),
        ),
      ),
    ];
  }

  /// A 24-dp circle with the category's glyph on its colour, as in Riwayat.
  Widget _categoryIcon(String? id, AppColors colors) {
    final category = widget.categories
        .where((category) => category.id == id)
        .firstOrNull;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glyph = category == null
        ? colors.ink2
        : categoryColor(category.color, colors.ink2);
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: category == null
            ? colors.well
            : glyph.withValues(alpha: dark ? 0.22 : 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(
        category == null
            ? Icons.category_outlined
            : categoryIcon(category.icon),
        size: 14,
        color: glyph,
      ),
    );
  }

  /// Directly under the date and wallet cell, because it is about them.
  List<Widget> _balanceNotice(TransactionDraft draft, AppColors colors) {
    final names = walletsNotAffected(
      draft,
      widget.wallets,
    ).map((wallet) => wallet.name).join(' dan ');
    if (names.isEmpty) return const [];
    return [
      Padding(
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
      ),
    ];
  }
}

class _NothingToChoose extends StatelessWidget {
  const _NothingToChoose({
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
