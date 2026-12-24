import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const _networkMessage = 'Tidak ada koneksi internet. Coba lagi.';
const _defaultMessage = 'Terjadi kesalahan. Coba lagi.';
const _expiredMessage = 'Sesi berakhir. Keluar lalu masuk lagi.';
const _invalidMessage = 'Isian tidak valid. Periksa lalu coba lagi.';

/// Indonesian copy per database error code. `DSxxx` codes are raised by the
/// Phase 3 and 6 migrations (PLAN.md §6); the others come from Postgres.
const _messages = {
  'DS101': 'Dompet ini sudah diarsipkan. Pilih dompet lain atau pulihkan dulu.',
  'DS102':
      'Dompet utama tidak bisa diarsipkan atau dihapus. '
      'Jadikan dompet lain sebagai utama dulu.',
  'DS103':
      'Harus selalu ada satu dompet utama. '
      'Pilih lewat menu "Jadikan dompet utama".',
  'DS201':
      'Kategori pengeluaran terakhir tidak bisa diarsipkan atau dihapus. '
      'Buat kategori pengeluaran lain dulu.',
  'DS202':
      'Kategori ini sudah diarsipkan. Pilih kategori lain atau pulihkan dulu.',
  'DS203': 'Jenis kategori tidak cocok dengan jenis transaksi.',
  'DS204': 'Pulihkan kategori induknya dulu.',
  'DS301': 'Total transaksi harus sama dengan jumlah semua baris.',
  'DS302': 'Pindah dana tidak boleh punya baris kategori.',
  'DS303': 'Jumlah harus lebih dari Rp0.',
  'DS304': 'Jenis transaksi tidak bisa diubah. Hapus lalu catat ulang.',
  'DS501': 'Budget hanya bisa dipasang di kategori pengeluaran induk.',
  'DS502': 'Kategori ini sudah diarsipkan, jadi tidak bisa diberi budget baru.',
  '22023': 'Data yang dikirim tidak lengkap. Periksa isian lalu coba lagi.',
  'P0002': 'Data tidak ditemukan. Mungkin sudah dihapus.',
  '23503': 'Data ini sudah dipakai, jadi tidak bisa dihapus. Arsipkan saja.',
  '42501': 'Kamu tidak punya akses ke data ini. Coba keluar lalu masuk lagi.',
  '23505': 'Data yang sama sudah ada.',
  '22003': 'Angka terlalu besar.',
  '23514': _invalidMessage,
  '23502': _invalidMessage,
  '22P02': _invalidMessage,
};

/// The only error the repositories throw. [message] is user-facing.
class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  factory AppFailure.from(Object error) => switch (error) {
    AppFailure() => error,
    PostgrestException(:final code) => AppFailure(
      _messages[code] ?? _defaultMessage,
      code: code,
    ),
    http.ClientException() ||
    SocketException() ||
    TimeoutException() ||
    // The login had to be refreshed first, and that request did not get out.
    AuthRetryableFetchException() => const AppFailure(_networkMessage),
    AuthException() => const AppFailure(_expiredMessage),
    _ => const AppFailure(_defaultMessage),
  };

  final String message;
  final String? code;

  /// The row is still referenced, so archiving is the way out.
  bool get offersArchive => code == '23503';

  @override
  String toString() => 'AppFailure($code): $message';
}

/// What an export read does not fit together, because another phone wrote to the
/// same data meanwhile.
const changedWhileReading = AppFailure(
  'Data berubah saat dibaca. Coba ekspor lagi.',
);

/// Runs a database call so that it can only throw [AppFailure].
Future<T> guardDb<T>(Future<T> Function() call) async {
  try {
    return await call();
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(AppFailure.from(error), stackTrace);
  }
}
