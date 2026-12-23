import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/date_time_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/rupiah_field.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../../core/widgets/solid/pill_segmented.dart';
import '../domain/wallet.dart';

/// Creates or edits a wallet. With [sheetTitle] it is a sheet page with
/// "Simpan" in its header (spec §7 item 9); without, it is only the fields and
/// a [submitLabel] button, for onboarding. After a successful [onSubmit] the
/// form stays disabled, because its screen is about to close.
class WalletForm extends StatefulWidget {
  const WalletForm({
    super.key,
    this.initial,
    this.sheetTitle,
    this.submitLabel = 'Simpan',
    required this.onSubmit,
    this.pickDateTime,
    this.now,
  });

  final Wallet? initial;

  /// The sheet header title; null for the form without a page of its own.
  final String? sheetTitle;

  /// The button under the fields, when there is no [sheetTitle].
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
  final _errorKey = GlobalKey();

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
      revealAfterBuild(_errorKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nameMissing = _name.text.trim().isEmpty;
    final inFuture = _openingAt.isAfter(_now());
    final onSave = !nameMissing && !inFuture && !_submitted ? _submit : null;
    final colors = AppColors.of(context);
    final error = _error == null
        ? null
        : Semantics(
            key: _errorKey,
            liveRegion: true,
            child: Text(
              _error!,
              key: const Key('wallet-form-error'),
              style: AppTypography.body.copyWith(color: colors.danger),
            ),
          );

    final fields = <Widget>[
      FormCell(
        children: [
          TextField(
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration: cellFieldDecoration(
              labelText: 'Nama dompet',
              hintText: 'mis. BCA, GoPay, Dompet tunai',
              errorText: _nameTouched && nameMissing
                  ? 'Nama wajib diisi'
                  : null,
              counterText: '',
              contentPadding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            ),
            onChanged: (_) => setState(() => _nameTouched = true),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Jenis',
              style: AppTypography.group.copyWith(color: colors.ink),
            ),
          ),
          PillSegmented<WalletKind>(
            segments: [
              for (final kind in WalletKind.values)
                ButtonSegment(value: kind, label: Text(kind.label)),
            ],
            selected: _kind,
            onChanged: (kind) => setState(() => _kind = kind),
          ),
        ],
      ),
      FormCell(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 10, 0, 4),
            child: RupiahField(
              controller: _balance,
              label: widget.initial == null ? 'Saldo saat ini' : 'Saldo awal',
            ),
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
        ],
      ),
    ];

    Widget column(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: children,
    );

    final title = widget.sheetTitle;
    if (title != null) {
      // The error sits above the first cell, where the header's "Simpan" is.
      return SheetPage(
        title: title,
        onSave: onSave,
        body: column([?error, ...fields]),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: column([
        ...fields,
        ?error,
        FilledButton(onPressed: onSave, child: Text(widget.submitLabel)),
      ]),
    );
  }
}
