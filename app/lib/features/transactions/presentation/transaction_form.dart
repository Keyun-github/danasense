import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/date_time_field.dart';
import '../../../core/widgets/rupiah_field.dart';
import '../../categories/domain/category.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';
import '../domain/transaction_options.dart';
import 'line_editor.dart';

/// Records or edits a transaction. After a successful [onSubmit] the form stays
/// disabled, because its screen is about to close.
class TransactionForm extends StatefulWidget {
  const TransactionForm({
    super.key,
    this.initial,
    required this.wallets,
    required this.categories,
    required this.now,
    required this.onSubmit,
    required this.onCreateWallet,
    required this.onCreateCategory,
    this.pickDateTime,
  });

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
    final colors = Theme.of(context).colorScheme;
    final categoryType = _type.categoryType;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (widget.initial == null)
            SegmentedButton<TransactionType>(
              showSelectedIcon: false,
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
              selected: {_type},
              onSelectionChanged: (types) =>
                  setState(() => _type = types.single),
            ),
          if (categoryType == null)
            ..._transferFields()
          else
            ..._lineFields(categoryType, draft.total),
          TextField(
            controller: _note,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
          ..._balanceNotice(draft),
          if (_error != null)
            Text(
              _error!,
              key: const Key('tx-form-error'),
              style: TextStyle(color: colors.error),
            ),
          if (problem != null)
            Text(problem, style: TextStyle(color: colors.onSurfaceVariant)),
          FilledButton(
            onPressed: problem != null || _submitted ? null : _submit,
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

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
        _NothingToChoose(
          message: 'Pindah dana butuh minimal dua dompet aktif.',
          action: 'Buat dompet',
          onPressed: widget.onCreateWallet,
        )
      else
        ChoiceField<String>(
          key: const Key('tx-to-wallet'),
          label: 'Ke dompet',
          value: _toWalletId,
          choices: destinations,
          onChanged: (id) => setState(() => _toWalletId = id),
        ),
      RupiahField(
        key: const Key('tx-transfer-amount'),
        controller: _transferAmount,
        label: 'Jumlah',
        onChanged: (_) => _refresh(),
      ),
      _dateField(),
    ];
  }

  List<Widget> _lineFields(CategoryType type, int total) {
    final choices = _categoryChoices(type);
    final titles = Theme.of(context).textTheme.titleMedium;
    return [
      _walletField('Dompet'),
      _dateField(),
      TextField(
        controller: _merchant,
        maxLength: 80,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: type == CategoryType.expense
              ? 'Toko / penerima (opsional)'
              : 'Dari siapa (opsional)',
          border: const OutlineInputBorder(),
          counterText: '',
        ),
      ),
      if (choices.isEmpty)
        _NothingToChoose(
          message: 'Belum ada kategori ${type.label.toLowerCase()}.',
          action: 'Buat kategori',
          onPressed: () => widget.onCreateCategory(type),
        ),
      for (final (index, line) in _lines.indexed)
        LineEditor(
          key: ObjectKey(line),
          line: line,
          index: index,
          type: type,
          categories: choices,
          onChanged: _refresh,
          onRemove: _lines.length > 1 ? () => _removeLine(line) : null,
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => setState(() => _lines.add(LineInput())),
          icon: const Icon(Icons.add),
          label: const Text('Tambah baris'),
        ),
      ),
      Row(
        spacing: 16,
        children: [
          Text('Total', style: titles),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                formatRupiah(total),
                key: const Key('tx-total'),
                style: titles,
              ),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _balanceNotice(TransactionDraft draft) {
    final names = walletsNotAffected(
      draft,
      widget.wallets,
    ).map((wallet) => wallet.name).join(' dan ');
    if (names.isEmpty) return const [];
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Icon(Icons.info_outline, size: 20),
          Expanded(
            child: Text(
              'Waktu ini sebelum saldo awal $names. Transaksi tetap dicatat, '
              'tetapi saldo $names tidak berubah.',
            ),
          ),
        ],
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
