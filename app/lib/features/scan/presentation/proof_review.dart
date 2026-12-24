import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/date_time_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/solid/form_cell.dart';
import '../../../core/widgets/solid/pill_segmented.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_options.dart';
import '../../transactions/presentation/form_parts.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/proof_draft.dart';
import '../domain/scan_result.dart';
import 'proof_sheets.dart';
import 'receipt_amount_sheets.dart';
import 'receipt_photo_view.dart';
import 'review_parts.dart';

/// "Periksa bukti" (Phase 5 spec §7.2): shows what the AI read from a BCA or
/// QRIS proof and lets the user correct all of it. After a successful
/// [onSubmit] it stays disabled, because its screen is about to close.
class ProofReview extends StatefulWidget {
  const ProofReview({
    super.key,
    required this.initial,
    required this.photo,
    required this.wallets,
    required this.categories,
    required this.now,
    required this.onSubmit,
    required this.onCreateWallet,
    this.pickDateTime,
  });

  final ProofDraft initial;
  final Uint8List photo;

  /// Archived ones included.
  final List<Wallet> wallets;
  final List<Category> categories;

  final DateTime Function() now;

  /// May throw [AppFailure].
  final Future<void> Function(ProofDraft proof) onSubmit;

  /// Called when a transfer has no wallet to go to. What was filled in stays.
  final VoidCallback onCreateWallet;

  /// Defaults to a date picker followed by a time picker.
  final DateTimePicker? pickDateTime;

  @override
  State<ProofReview> createState() => _ProofReviewState();
}

class _ProofReviewState extends State<ProofReview> {
  late ProofDraft _proof = widget.initial;
  late final _party = TextEditingController(text: _proof.party);
  late final _note = TextEditingController(text: _proof.note);

  bool _submitted = false;
  String? _error;
  final _errorKey = GlobalKey();

  @override
  void dispose() {
    _party.dispose();
    _note.dispose();
    super.dispose();
  }

  void _change(ProofDraft proof) => setState(() => _proof = proof);

  Future<void> _editTotal() async {
    final total = await editTotal(
      context,
      _proof.total,
      label: 'Nominal',
      note: _proof.isBca
          ? 'Isi jumlah yang dikirim, tanpa biaya admin.'
          : 'Isi jumlah yang kamu bayar.',
    );
    if (!mounted) return;
    final proof = _proof.checked(ProofDoubt.total);
    _change(total == null ? proof : proof.copyWith(total: total));
  }

  Future<void> _editFee() async {
    final fee = await editFee(context, (
      amount: _proof.fee,
      categoryId: _proof.feeCategoryId,
    ), widget.categories);
    if (!mounted || fee == null) return;
    _change(_proof.copyWith(fee: fee.amount, feeCategoryId: fee.categoryId));
  }

  Future<void> _editReference() async {
    final reference = await editReference(context, _proof.reference);
    if (!mounted) return;
    final proof = _proof.checked(ProofDoubt.reference);
    _change(reference == null ? proof : proof.copyWith(reference: reference));
  }

  Future<void> _submit() async {
    // A second tap can arrive before the disabled button is drawn.
    if (_submitted) return;
    // What is typed from now on would not be saved.
    FocusManager.instance.primaryFocus?.unfocus();
    final proof = _proof;
    setState(() {
      _submitted = true;
      _error = null;
    });
    try {
      await widget.onSubmit(proof);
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
    final proof = _proof;
    return SheetPage(
      title: 'Periksa bukti',
      onSave: proof.problem == null && !_submitted ? _submit : null,
      body: AbsorbPointer(
        absorbing: _submitted,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TotalButton(
              key: const Key('proof-total'),
              label: 'Nominal',
              total: proof.total ?? 0,
              onTap: _editTotal,
            ),
            if (_error case final error?)
              ReviewError(
                error,
                key: _errorKey,
                textKey: const Key('proof-error'),
              ),
            if (proof.statusWarning case final warning?) ..._status(warning),
            _Problem(proof.problem),
            if (proof.doubts.contains(ProofDoubt.total))
              const ReviewMark('Periksa nominal. AI kurang yakin.'),
            if (proof.possibleDuplicate)
              const ReviewMark('Bukti ini mungkin sudah dicatat.'),
            Align(
              child: TextButton.icon(
                onPressed: () => showReceiptPhoto(
                  context,
                  widget.photo,
                  label: 'Foto bukti',
                ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Lihat foto bukti'),
              ),
            ),
            const SizedBox(height: 8),
            if (proof.isBca) ...[
              PillSegmented<TransactionType>(
                segments: [
                  for (final type in const [
                    TransactionType.expense,
                    TransactionType.transfer,
                  ])
                    ButtonSegment(value: type, label: Text(type.label)),
                ],
                selected: proof.type,
                onChanged: (type) => _change(_proof.copyWith(type: type)),
              ),
              const SizedBox(height: 16),
            ],
            FormCell(children: _aboutFields(proof)),
            if (proof.doubts.contains(ProofDoubt.date))
              const ReviewMark('Periksa tanggal. AI kurang yakin.'),
            // Directly under the date and wallet cell: it is about them.
            BalanceNotice(
              walletsNotAffected(proof.toTransaction(), widget.wallets),
            ),
            const SizedBox(height: 16),
            FormCell(children: _detailRows(proof)),
            if (proof.doubts.contains(ProofDoubt.reference))
              const ReviewMark('Periksa nomor referensi. AI kurang yakin.'),
            const SizedBox(height: 16),
            FormCell(
              children: [
                TextField(
                  controller: _note,
                  maxLength: kMaxNoteLength,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: cellTextDecoration('Catatan (opsional)'),
                  onChanged: (text) => _change(_proof.copyWith(note: text)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The proof does not say it succeeded: the user must know better.
  List<Widget> _status(String warning) {
    final colors = AppColors.of(context);
    final confirmed = _proof.statusConfirmed;
    final color = confirmed ? colors.ink : colors.danger;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            Icon(
              confirmed
                  ? Icons.check_circle_outline_rounded
                  : Icons.error_outline_rounded,
              size: 20,
              color: color,
            ),
            Flexible(
              child: Text(
                warning,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
      Align(
        child: OutlinedButton(
          onPressed: () =>
              _change(_proof.copyWith(statusConfirmed: !confirmed)),
          child: Text(
            confirmed ? 'Batalkan' : 'Uangnya sudah terkirim',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ];
  }

  List<Widget> _aboutFields(ProofDraft proof) {
    final now = widget.now();
    return [
      if (!proof.isTransfer)
        TextField(
          controller: _party,
          maxLength: kMaxNameLength,
          textCapitalization: TextCapitalization.words,
          // A name is not a dictionary word: the keyboard must not replace it.
          // Gboard ignores `autocorrect` unless suggestions are off as well.
          autocorrect: false,
          enableSuggestions: false,
          decoration: cellTextDecoration(proof.isBca ? 'Penerima' : 'Toko'),
          onChanged: (text) => _change(_proof.copyWith(party: text)),
        ),
      if (proof.account case final account?)
        ReviewRow(
          key: const Key('proof-account'),
          label: 'Rekening',
          value: _value(account),
        ),
      DateTimeField(
        key: const Key('proof-date'),
        label: 'Tanggal',
        value: proof.occurredAt,
        // Later dates are allowed, but a mistyped decade is not.
        lastDate: DateTime(now.year + 1, now.month, now.day),
        onChanged: (picked) => _change(_proof.copyWith(occurredAt: picked)),
        onClosed: () => _change(_proof.checked(ProofDoubt.date)),
        pick: widget.pickDateTime,
      ),
      ChoiceField<String>(
        key: const Key('proof-wallet'),
        label: proof.isTransfer ? 'Dari dompet' : 'Dompet',
        value: proof.walletId,
        placeholder: 'Pilih dompet',
        choices: walletChoices(widget.wallets),
        onChanged: (id) => _change(_proof.withWallet(id)),
      ),
      if (proof.isTransfer) _toWalletField(proof) else _categoryField(proof),
    ];
  }

  Widget _toWalletField(ProofDraft proof) {
    final destinations = walletChoices(
      widget.wallets,
      exceptId: proof.walletId,
    );
    if (destinations.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: NothingToChoose(
          message: 'Pindah dana butuh minimal dua dompet aktif.',
          action: 'Buat dompet',
          onPressed: widget.onCreateWallet,
        ),
      );
    }
    return ChoiceField<String>(
      key: const Key('proof-to-wallet'),
      label: 'Ke dompet',
      value: proof.toWalletId,
      placeholder: 'Pilih dompet',
      choices: destinations,
      onChanged: (id) => _change(_proof.copyWith(toWalletId: id)),
    );
  }

  Widget _categoryField(ProofDraft proof) => ChoiceField<String>(
    key: const Key('proof-category'),
    label: 'Kategori',
    value: proof.categoryId,
    placeholder: 'Pilih kategori',
    choices: categoryChoices(widget.categories, CategoryType.expense),
    onChanged: (id) => _change(_proof.copyWith(categoryId: id)),
  );

  List<Widget> _detailRows(ProofDraft proof) => [
    if (proof.isBca)
      ReviewRow(
        key: const Key('proof-fee'),
        label: 'Biaya admin',
        value: _value(_feeText(proof)),
        onTap: _editFee,
      ),
    ReviewRow(
      key: const Key('proof-reference'),
      label: 'No. referensi',
      value: _value(
        proof.reference.isNotEmpty
            ? proof.reference
            // Not read, or cleared by the user.
            : widget.initial.reference.isEmpty
            ? 'Tidak terbaca'
            : 'Tidak ada',
      ),
      onTap: _editReference,
    ),
  ];

  String _feeText(ProofDraft proof) {
    if (proof.fee == 0) return 'Tidak ada';
    final category = widget.categories
        .where((category) => category.id == proof.feeCategoryId)
        .firstOrNull;
    return '${formatRupiah(proof.fee)} · ${category?.name ?? 'Pilih kategori'}';
  }

  Widget _value(String text) => Text(
    text,
    style: AppTypography.money(AppTypography.formValue)
        .copyWith(color: AppColors.of(context).ink2),
  );
}

/// What still locks "Simpan".
class _Problem extends StatelessWidget {
  const _Problem(this.text);

  final String? text;

  @override
  Widget build(BuildContext context) => Semantics(
    key: const Key('proof-status'),
    container: true,
    liveRegion: true,
    child: text == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              text!,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: AppColors.of(context).ink2,
              ),
            ),
          ),
  );
}
