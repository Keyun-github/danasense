import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors.dart';

const _expired = 'Sesi berakhir. Keluar lalu masuk lagi.';

/// Indonesian copy per code of the `extract-document` function (spec §8.3).
const _messages = {
  'UNAUTHORIZED': _expired,
  'NO_WALLET': 'Buat dompet dulu.',
  'NO_CATEGORY': 'Buat kategori pengeluaran dulu.',
  'BAD_REQUEST': 'Foto tidak bisa dibaca. Coba foto lain.',
  'IMAGE_TOO_LARGE': 'Foto terlalu besar. Coba foto ulang.',
  'DAILY_LIMIT':
      'Batas 30 scan hari ini sudah habis. Coba besok atau catat manual.',
  'AI_BUSY': 'Pembaca struk sedang sibuk. Coba lagi sebentar.',
  'AI_QUOTA':
      'Kuota pembaca struk hari ini habis. Coba besok atau catat manual.',
  'AI_FAILED': 'Struk belum bisa dibaca. Coba lagi atau foto ulang.',
};

/// Why a receipt could not be read, for the user.
AppFailure readFailure(Object error) {
  switch (error) {
    case TimeoutException():
      return const AppFailure(
        'Pembaca struk terlalu lama menjawab. Coba lagi.',
      );
    case FunctionsFetchException(:final Object details):
      return AppFailure.from(details);
    case FunctionException(:final status, :final details):
      // The gateway in front of the function has codes of its own, texts and
      // numbers. Of those only a refused login matters.
      final code = details is Map ? details['code'] : null;
      final message = _messages[code] ?? (status == 401 ? _expired : null);
      if (message != null) return AppFailure(message, code: '$code');
  }
  return AppFailure.from(error);
}

/// Why a receipt could not be saved, for the user.
AppFailure saveFailure(Object error) {
  final failure = AppFailure.from(error);
  // This scan already belongs to another transaction.
  return failure.code == '23505'
      ? const AppFailure(
          'Struk ini sudah dicatat. Cek di Riwayat.',
          code: '23505',
        )
      : failure;
}
