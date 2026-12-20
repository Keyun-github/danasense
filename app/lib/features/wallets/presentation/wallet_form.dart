import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../../../core/widgets/date_time_field.dart';
import '../../../core/widgets/rupiah_field.dart';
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
  final DateTimePicker? pickDateTime;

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
          RupiahField(
            controller: _balance,
            label: widget.initial == null ? 'Saldo saat ini' : 'Saldo awal',
          ),
          DateTimeField(
            key: const Key('opening-date'),
            label: 'Per tanggal',
            value: _openingAt,
            lastDate: _now(),
            onChanged: (picked) => setState(() => _openingAt = picked),
            helperText:
                'Isi saldo yang kamu lihat di aplikasi '
                'bank/e-wallet saat ini. Transaksi sebelum waktu ini '
                'tidak mengubah saldo.',
            errorText: inFuture ? 'Waktu tidak boleh di masa depan.' : null,
            pick: widget.pickDateTime,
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
