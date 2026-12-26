import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/dates.dart';
import '../core/money.dart';
import '../core/theme/app_typography.dart';
import '../features/scan/domain/quantity.dart';
import '../features/scan/domain/scan_result.dart';

/// What a picture says, row by row. One without any text is a line.
typedef SampleRow = ({String left, String right, bool strong});

SampleRow _row(String left, [String right = '', bool strong = false]) =>
    (left: left, right: right, strong: strong);

final _line = _row('');

/// The same plain layout for every kind, so that it looks like no real shop or
/// bank.
List<SampleRow> sampleRows(ScanResult scan) {
  final transfer = scan.transfer;
  final isReceipt = scan.kind == DocumentKind.receipt;
  return [
    _row('CONTOH', '', true),
    _row(switch (scan.kind) {
      DocumentKind.receipt => 'Struk belanja',
      DocumentKind.bcaTransfer => 'Bukti transfer',
      _ => 'Bukti pembayaran QRIS',
    }),
    _row(formatDateTime(scan.occurredAt!)),
    _line,
    if (isReceipt) ...[
      _row(scan.merchant!, '', true),
      for (final item in scan.items)
        if (item.quantity == kOneUnit)
          _row(item.name, formatRupiah(item.amount))
        else ...[
          _row(item.name),
          _row(
            '${formatQuantity(item.quantity)} × '
            '${formatRupiah(item.unitPrice!)}',
            formatRupiah(item.amount),
          ),
        ],
      _line,
      _row('Pajak', formatRupiah(scan.tax)),
      _row('Total', formatRupiah(scan.total!), true),
    ] else ...[
      _row('Kepada', scan.merchant!, true),
      if (transfer.bank != null) _row('Bank', transfer.bank!),
      if (transfer.account != null) _row('Rekening', transfer.account!),
      _line,
      _row('Nominal', formatRupiah(scan.total!), true),
      if (scan.adminFee > 0) _row('Biaya admin', formatRupiah(scan.adminFee)),
      _line,
      if (transfer.note != null) _row('Catatan', transfer.note!),
      if (transfer.status != null) _row('Status', transfer.status!),
      if (scan.reference != null) _row('No. referensi', scan.reference!),
    ],
  ];
}

const double _width = 720;

/// Tall like a phone photo, so that the small picture on Scan cuts off nothing
/// at the sides.
const double _minHeight = 920;
const double _margin = 56;
const double _gap = 24;
const double _rowSpace = 18;
const double _lineSpace = 22;

/// A PNG, 720 wide.
Future<Uint8List> drawSample(ScanResult scan) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawColor(_white, BlendMode.src);
  var y = _margin;
  for (final (index, row) in sampleRows(scan).indexed) {
    if (row == _line) {
      y += _lineSpace - _rowSpace;
      canvas.drawRect(
        Rect.fromLTWH(_margin, y, _width - 2 * _margin, 2),
        Paint()..color = _grey,
      );
      y += 2 + _lineSpace;
      continue;
    }
    final style = TextStyle(
      fontFamily: AppTypography.family,
      color: _black,
      fontSize: index == 0 ? 72 : 30,
      fontWeight: index == 0
          ? FontWeight.w800
          : row.strong
          ? FontWeight.w700
          : FontWeight.w500,
      height: 1.3,
    );
    const room = _width - 2 * _margin;
    final right = _layOut(row.right, style, room);
    final left = _layOut(row.left, style, room - right.width - _gap);
    left.paint(canvas, Offset(_margin, y));
    right.paint(canvas, Offset(_width - _margin - right.width, y));
    y += math.max(left.height, right.height) + _rowSpace;
    left.dispose();
    right.dispose();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    _width.toInt(),
    math.max(_minHeight, y - _rowSpace + _margin).ceil(),
  );
  picture.dispose();
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);
const _grey = Color(0xFFD1D1D6);

TextPainter _layOut(String text, TextStyle style, double maxWidth) =>
    TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
