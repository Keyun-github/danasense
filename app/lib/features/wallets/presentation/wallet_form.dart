import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../domain/wallet.dart';

/// Creates or edits a wallet. After a successful [onSubmit] the form stays
/// disabled, because its screen is about to close.
class WalletForm extends StatefulWidget {
  const WalletForm({
    super.key,
    this.initial,
    required this.submitLabel,
    required this.onSubmit,
    this.pickDateTime,
    this.now,
  });

  final Wallet? initial;
  final String submitLabel;

  /// May throw [AppFailure].
  final Future<void> Function(WalletDraft draft) onSubmit;

  /// Defaults to a date picker followed by a time picker.
  final Future<DateTime?> Function(BuildContext context, DateTime initial)?
  pickDateTime;

  /// Clock, replaceable in tests.
  final DateTime Function()? now;

  @override
  State<WalletForm> createState() => _WalletFormState();
}

class _WalletFormState extends State<WalletForm> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _balance = TextEditingController(text: _initialBalance());
  late WalletKind _kind = widget.initial?.kind ?? WalletKind.bank;
  late DateTime _openingAt =
      widget.initial?.openingBalanceAt ?? truncateToMinute(_now());

  bool _nameTouched = false;
  bool _submitted = false;
  String? _error;

  DateTime _now() => (widget.now ?? DateTime.now)();

  String? _initialBalance() {
    final balance = widget.initial?.openingBalance;
    return balance == null
        ? null
        : formatRupiah(balance).replaceFirst('Rp', '');
  }

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _pickOpeningAt() async {
    final picked = await (widget.pickDateTime ?? _pickDateThenTime)(
      context,
      _openingAt.toLocal(),
    );
    if (picked != null && mounted) {
      setState(() => _openingAt = truncateToMinute(picked));
    }
  }

  Future<DateTime?> _pickDateThenTime(
    BuildContext context,
    DateTime initial,
  ) async {
    final today = _now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(today) ? today : initial,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (date == null || !context.mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _submit() async {
    // A second tap can arrive before the disabled button is drawn.
    if (_submitted) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        WalletDraft(
          name: _name.text.trim(),
          kind: _kind,
          openingBalance: parseRupiah(_balance.text) ?? 0,
          openingBalanceAt: _openingAt,
        ),
      );
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _submitted = false;
        _error = failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final nameMissing = _name.text.trim().isEmpty;
    final inFuture = _openingAt.isAfter(_now());
    final canSubmit = !nameMissing && !inFuture && !_submitted;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          TextField(
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Nama dompet',
              hintText: 'mis. BCA, GoPay, Dompet tunai',
              border: const OutlineInputBorder(),
              errorText: _nameTouched && nameMissing
                  ? 'Nama wajib diisi'
                  : null,
            ),
            onChanged: (_) => setState(() => _nameTouched = true),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text('Jenis', style: Theme.of(context).textTheme.labelLarge),
              SegmentedButton<WalletKind>(
                showSelectedIcon: false,
                segments: [
                  for (final kind in WalletKind.values)
                    ButtonSegment(value: kind, label: Text(kind.label)),
                ],
                selected: {_kind},
                onSelectionChanged: (kinds) =>
                    setState(() => _kind = kinds.single),
              ),
            ],
          ),
          TextField(
            controller: _balance,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[RupiahInputFormatter()],
            decoration: InputDecoration(
              labelText: widget.initial == null
                  ? 'Saldo saat ini'
                  : 'Saldo awal',
              prefixText: 'Rp',
              border: const OutlineInputBorder(),
            ),
          ),
          InkWell(
            key: const Key('opening-date'),
            onTap: _pickOpeningAt,
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Per tanggal',
                border: const OutlineInputBorder(),
                suffixIcon: const Icon(Icons.edit_calendar),
                helperMaxLines: 4,
                helperText:
                    'Isi saldo yang kamu lihat di aplikasi '
                    'bank/e-wallet saat ini. Transaksi sebelum waktu ini '
                    'tidak mengubah saldo.',
                errorText: inFuture ? 'Waktu tidak boleh di masa depan.' : null,
              ),
              child: Text(formatDateTime(_openingAt)),
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              key: const Key('wallet-form-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: canSubmit ? _submit : null,
            child: Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}
