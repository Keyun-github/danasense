import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glass/sheet_page.dart';
import '../../../core/widgets/rupiah_field.dart';
import '../../../core/widgets/signed_rupiah_field.dart';
import '../../../core/widgets/solid/form_cell.dart';

/// What a receipt adds to or takes off the sum of its items.
typedef Extras = ({int tax, int service, int discount, int rounding});

/// Asks for the total, called [label]. Null when closed without "Selesai".
Future<int?> editTotal(
  BuildContext context,
  int? total, {
  String label = 'Total',
  String note = 'Isi jumlah yang kamu bayar.',
}) => openEditSheet(context, _TotalSheet(total, label: label, note: note));

/// Asks for the extras. Null when closed without "Selesai".
Future<Extras?> editExtras(BuildContext context, Extras extras) =>
    openEditSheet(context, _ExtrasSheet(extras));

/// Opens a sheet that changes one part of a receipt or proof, above its review
/// screen.
Future<T?> openEditSheet<T>(BuildContext context, Widget sheet) =>
    Navigator.of(context).push(
      sheetRoute<T>(
        reduceMotion: MediaQuery.disableAnimationsOf(context),
        child: sheet,
      ),
    );

/// The digits of [amount] for a rupiah field; empty for nothing.
String amountText(int? amount) => amount == null || amount == 0
    ? ''
    : formatRupiah(amount.abs()).replaceFirst('Rp', '');

/// The boxes of an edit sheet, with [note] under them.
class EditFields extends StatelessWidget {
  const EditFields({super.key, required this.children, this.note});

  final List<Widget> children;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        FormCell(
          children: [
            for (final child in children)
              Padding(padding: const EdgeInsets.all(12), child: child),
          ],
        ),
        if (note case final note?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              note,
              style: AppTypography.caption.copyWith(
                color: AppColors.of(context).ink2,
              ),
            ),
          ),
      ],
    );
  }
}

class _TotalSheet extends StatefulWidget {
  const _TotalSheet(this.total, {required this.label, required this.note});

  final int? total;
  final String label;
  final String note;

  @override
  State<_TotalSheet> createState() => _TotalSheetState();
}

class _TotalSheetState extends State<_TotalSheet> {
  late final _total = TextEditingController(text: amountText(widget.total));

  @override
  void dispose() {
    _total.dispose();
    super.dispose();
  }

  /// 0 while nothing usable is typed.
  int get _amount => parseRupiah(_total.text) ?? 0;

  // Reads the field again: it can be newer than the last build.
  void _finish() {
    if (_amount > 0) Navigator.pop(context, _amount);
  }

  @override
  Widget build(BuildContext context) {
    return SheetPage(
      title: widget.label,
      saveLabel: 'Selesai',
      onSave: _amount > 0 ? _finish : null,
      body: EditFields(
        note: widget.note,
        children: [
          FieldBox(
            child: RupiahField(
              key: const Key('total-field'),
              controller: _total,
              label: widget.label,
              borderless: true,
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExtrasSheet extends StatefulWidget {
  const _ExtrasSheet(this.extras);

  final Extras extras;

  @override
  State<_ExtrasSheet> createState() => _ExtrasSheetState();
}

class _ExtrasSheetState extends State<_ExtrasSheet> {
  late final _tax = TextEditingController(text: amountText(widget.extras.tax));
  late final _service = TextEditingController(
    text: amountText(widget.extras.service),
  );
  late final _discount = TextEditingController(
    text: amountText(widget.extras.discount),
  );
  late final _rounding = TextEditingController(
    text: amountText(widget.extras.rounding),
  );
  late bool _roundedDown = widget.extras.rounding < 0;

  @override
  void dispose() {
    _tax.dispose();
    _service.dispose();
    _discount.dispose();
    _rounding.dispose();
    super.dispose();
  }

  void _finish() {
    int amount(TextEditingController field) => parseRupiah(field.text) ?? 0;
    final Extras extras = (
      tax: amount(_tax),
      service: amount(_service),
      discount: amount(_discount),
      rounding: _roundedDown ? -amount(_rounding) : amount(_rounding),
    );
    Navigator.pop(context, extras);
  }

  @override
  Widget build(BuildContext context) {
    return SheetPage(
      title: 'Pajak & potongan',
      saveLabel: 'Selesai',
      onSave: _finish,
      body: EditFields(
        note: 'Kosongkan yang tidak ada di struk.',
        children: [
          for (final (key, label, controller) in [
            ('extra-tax', 'Pajak', _tax),
            ('extra-service', 'Service', _service),
            ('extra-discount', 'Diskon', _discount),
          ])
            FieldBox(
              child: RupiahField(
                key: Key(key),
                controller: controller,
                label: label,
                borderless: true,
              ),
            ),
          SignedRupiahField(
            key: const Key('extra-rounding'),
            controller: _rounding,
            label: 'Pembulatan',
            negative: _roundedDown,
            onChanged: (negative) => setState(() => _roundedDown = negative),
          ),
        ],
      ),
    );
  }
}
