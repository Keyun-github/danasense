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
  'AI_BUSY': 'Pembaca foto sedang sibuk. Coba lagi sebentar.',
  'AI_QUOTA':
      'Kuota pembaca foto hari ini habis. Coba besok atau catat manual.',
  'AI_FAILED': 'Foto belum bisa dibaca. Coba lagi atau foto ulang.',
};

/// Why a photo could not be read, for the user.
AppFailure readFailure(Object error) {
  switch (error) {
    case TimeoutException():
      return const AppFailure('Pembaca foto terlalu lama menjawab. Coba lagi.');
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
AppFailure saveFailure(Object error) =>
    // This scan already belongs to another transaction.
    _onDuplicate(error, 'Struk ini sudah dicatat. Cek di Riwayat.');

/// Why a proof could not be saved, for the user.
AppFailure proofSaveFailure(Object error) => _onDuplicate(
  // Also when another payment has this reference number: some apps may use
  // short numbers more than once.
  error,
  'Bukti atau nomor referensi ini sudah tercatat. Cek di Riwayat. '
  'Kalau ini pembayaran lain, kosongkan No. referensi.',
);

AppFailure _onDuplicate(Object error, String message) {
  final failure = AppFailure.from(error);
  return failure.code == '23505' ? AppFailure(message, code: '23505') : failure;
}
