import 'dart:async';
import 'dart:io';

import 'package:danasense/core/errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const _network = 'Tidak ada koneksi internet. Coba lagi.';
const _fallback = 'Terjadi kesalahan. Coba lagi.';
const _invalid = 'Isian tidak valid. Periksa lalu coba lagi.';

const _copy = {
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
  '23514': _invalid,
  '23502': _invalid,
  '22P02': _invalid,
};

void main() {
  test('a login that cannot be refreshed: no internet, or expired', () {
    expect(
      AppFailure.from(AuthRetryableFetchException(message: 'x')).message,
      _network,
    );
    expect(
      AppFailure.from(const AuthException('Refresh token not found')).message,
      'Sesi berakhir. Keluar lalu masuk lagi.',
    );
  });

  for (final MapEntry(key: code, value: message) in _copy.entries) {
    test('$code has its Indonesian message', () {
      final failure = AppFailure.from(
        PostgrestException(message: 'x', code: code),
      );
      expect(failure.message, message);
      expect(failure.code, code);
      expect(failure.offersArchive, code == '23503');
    });
  }

  test('network problems share one message', () {
    for (final error in [
      http.ClientException('x'),
      const SocketException('x'),
      TimeoutException('x'),
    ]) {
      expect(AppFailure.from(error).message, _network);
    }
  });

  test('anything unknown gets the default message, never the raw text', () {
    expect(
      AppFailure.from(const PostgrestException(message: 'x', code: 'XX000'))
          .message,
      _fallback,
    );
    expect(AppFailure.from(StateError('x')).message, _fallback);
  });

  test('an AppFailure passes through unchanged', () {
    const failure = AppFailure('Pesan uji', code: 'DS102');
    expect(identical(AppFailure.from(failure), failure), isTrue);
  });
}
