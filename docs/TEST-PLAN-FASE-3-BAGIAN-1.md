# Test plan Fase 3 Bagian 1: aturan database pencatatan manual

Disusun 19 Desember 2026 untuk commit `9de2877` sampai `089425e` di branch `development`.

## 1. Yang berubah

| Bagian    | Isi                                                                                                                       | Bisa dites sekarang?                                   |
| --------- | ------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------ |
| Dompet    | Satu dompet utama, saldo awal per tanggal, arsip, gate "harus punya dompet"                                               | Ya                                                     |
| Kategori  | Kategori pengeluaran terakhir tidak bisa hilang, arsip induk ikut mengarsipkan sub                                        | Ya                                                     |
| Transaksi | Simpan/ubah header dan baris sekaligus, total harus sama dengan jumlah baris, aturan pindah dana                          | Ya                                                     |
| Saldo     | `v_wallet_balances` dan `expense_total_between`                                                                           | Ya                                                     |
| Dokumen   | Desain Fase 3, rencana Bagian 1 dan 2, keputusan D3 dan D5                                                                | Tidak perlu                                            |
| Aplikasi  | Belum ada perubahan di `app/`. Bagian 2 (onboarding, layar Dompet dan Kategori, gate Scan) baru berupa rencana tanpa kode | Belum. Tampilan di HP/emulator masih sama seperti dulu |
| Eval Groq | Commit `33dbb9d`                                                                                                          | Ada di [TEST-PLAN-FASE-2.md](TEST-PLAN-FASE-2.md)      |

Semua perubahan database ada di satu file:
`supabase/migrations/20261219122653_phase3_manual_recording.sql`.

## 2. Kondisi awal (diperiksa 19 Desember 2026)

| Pemeriksaan                                     | Hasil                                                                 |
| ----------------------------------------------- | --------------------------------------------------------------------- |
| `deno task test`                                | 82 lolos                                                              |
| `flutter analyze`, `flutter test`               | Bersih, 11 lolos                                                      |
| Versi migrasi di cloud                          | Sama dengan file di repo (2 migrasi)                                  |
| Isi fungsi di cloud                             | 27 dari 27 identik dengan file migrasi                                |
| Akses tanpa login ke API cloud                  | Ditolak: tabel, saldo, dan fungsi 401; schema `private` 406           |
| Security Advisor Supabase                       | 1 peringatan: perlindungan password bocor mati (login memakai Google) |
| Data di cloud                                   | Masih kosong                                                          |
| Tes database (bagian A) dan skenario (bagian B) | Lolos semua: 176 dan 55, lihat bagian 7                               |

## 3. Cara menjalankan

Semua tes memakai database **lokal** di Docker. Database cloud tidak tersentuh. Jangan jalankan
`supabase db push` atau perintah dengan `--linked`, karena keduanya mengenai cloud.

**Langkah 1.** Pasang Supabase CLI versi 3 (sekali saja):

```bash
npm install -g supabase@3.7.0
```

**Langkah 2.** Nyalakan Docker, lalu tunggu sampai statusnya _running_:

```bash
open -a Docker
```

**Langkah 3.** Masuk ke folder proyek:

```bash
cd /Users/kenisantoso/Documents/GitHub/danasense
```

**Langkah 4.** Nyalakan database lokal. Pertama kali lama karena mengunduh image Postgres:

```bash
supabase db start
```

**Langkah 5.** Ulang database dari nol supaya kedua migrasi terpasang bersih:

```bash
supabase db reset
```

**Langkah 6.** Jalankan tes otomatis (bagian A):

```bash
supabase test db
```

**Langkah 7.** Jalankan skenario sehari-hari (bagian B):

```bash
docker exec -i supabase_db_danasense psql -U postgres < docs/TEST-PLAN-FASE-3-BAGIAN-1.sql
```

**Langkah 8.** Selesai, matikan database lokal:

```bash
supabase stop
```

### Kalau ada masalah

| Pesan                                 | Artinya dan solusinya                                                                                  |
| ------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `Cannot connect to the Docker daemon` | Docker belum siap. Ulangi langkah 2 dan tunggu                                                         |
| `port is already allocated`           | Port 54322 dipakai proyek Supabase lain. Jalankan `supabase stop` di proyek itu                        |
| `No such container`                   | Database belum menyala (langkah 4), atau namanya berbeda. Cek dengan `docker ps --format '{{.Names}}'` |
| `not ok 12 - …` di bagian A           | Tes nomor 12 gagal. Simpan teks setelah tanda `-` dan baris `have` / `want` di bawahnya                |
| `GAGAL B6c …` di bagian B             | Langkah itu salah. Baris tersebut menampilkan nilai yang didapat dan yang seharusnya                   |

## 4. Bagian A: tes otomatis

| ID | Perintah                 | Hasil yang benar                        |
| -- | ------------------------ | --------------------------------------- |
| A1 | `supabase db reset`      | Dua migrasi terpasang tanpa error       |
| A2 | `supabase test db`       | `Files=6, Tests=176` dan `Result: PASS` |
| A3 | `deno task test`         | `82 passed`                             |
| A4 | `cd app && flutter test` | `+11: All tests passed!`                |

A2 hanya mencetak `ok` per file. Untuk melihat nama setiap tes di satu file:

```bash
docker exec -i supabase_db_danasense psql -U postgres -qAt < supabase/tests/database/wallets.test.sql
```

Isi A2 per file:

| File                       | Jumlah | Yang dibuktikan                                      |
| -------------------------- | ------ | ---------------------------------------------------- |
| `rls.test.sql`             | 32     | Aturan Fase 1 tidak rusak: data antar user terpisah  |
| `wallets.test.sql`         | 30     | Dompet utama, arsip, hapus, gate dompet              |
| `categories.test.sql`      | 22     | Kategori terakhir, arsip berantai, ganti tipe        |
| `transactions.test.sql`    | 14     | Total sama dengan baris, aturan pindah dana          |
| `transaction_rpc.test.sql` | 44     | Simpan dan ubah transaksi, semua input salah ditolak |
| `balances.test.sql`        | 34     | Saldo, total bulanan, isolasi antar user, hapus akun |

## 5. Bagian B: skenario sehari-hari

Skrip [TEST-PLAN-FASE-3-BAGIAN-1.sql](TEST-PLAN-FASE-3-BAGIAN-1.sql) meniru cara aplikasi nanti
memakai database, dari akun baru sampai user lain mencoba mengintip. Hasil yang benar: **55 baris
`LOLOS`, tanpa `GAGAL` dan tanpa `ERROR`**. Semua data dibuang di akhir, jadi aman diulang.

| ID       | Skenario                                                       | Hasil yang benar                                               |
| -------- | -------------------------------------------------------------- | -------------------------------------------------------------- |
| B1, B2   | Akun baru membuat dompet dan kategori pertama                  | Kedua gate terbuka, BCA jadi dompet utama                      |
| B3       | Belanja dua kategori dari BCA (saldo awal Rp1.000.000)         | Total Rp43.000, saldo Rp957.000                                |
| **B4**   | Belanja tepat di waktu saldo awal                              | Terhitung                                                      |
| B5       | Belanja sebelum waktu saldo awal                               | Tercatat, saldo tidak berubah                                  |
| **B6**   | Pindah dana Rp50.000 dari BCA ke GoPay                         | BCA berkurang **dan** GoPay bertambah                          |
| **B7**   | Pindah dana yang hanya masuk hitungan dompet tujuan            | Hanya dompet tujuan berubah                                    |
| B8, B9   | Ganti dompet sebuah transaksi, lalu hapus transaksi lain       | Saldo semua dompet menyesuaikan                                |
| **B10**  | Waktu saldo awal dimundurkan                                   | Transaksi lama ikut terhitung                                  |
| B11      | Total pengeluaran Desember                                     | Rp70.000, pindah dana tidak ikut                               |
| B12      | Dompet utama diarsipkan, dikosongkan, dipindah, **dipulihkan** | Selalu tepat satu dompet utama                                 |
| B13      | Dompet arsip                                                   | Ditolak untuk transaksi baru, transaksi lama masih bisa diubah |
| B14      | Kategori arsip dan kategori terakhir                           | Aturan `DS201`, `DS202`, `DS204` jalan                         |
| **B15**  | Tanggal kosong, angka terlalu besar                            | Ditolak, tidak ada transaksi setengah jadi                     |
| B16, B17 | User lain dan tamu tanpa login                                 | Tidak melihat dan tidak bisa mengubah apa pun                  |

Yang ditebalkan belum dicakup tes otomatis di bagian A.

## 6. Celah yang ditemukan

| ID | Celah                                                                                                                                                                    | Dampak                                                                                                                                                 | Usulan                                                            |
| -- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------- |
| G1 | Tes otomatis tidak pernah mengecek uang **masuk** ke dompet tujuan pindah dana. Satu-satunya pindah dana di `balances.test.sql` terjadi sebelum saldo awal dompet tujuan | **Sedang.** Terbukti: rumus uang masuk dirusak dengan sengaja di database lokal, 176 tes tetap lolos, sedangkan skenario B menangkapnya (6 `GAGAL`)    | Tambahkan B6 dan B7 ke `balances.test.sql`                        |
| G2 | `update_transaction_with_lines` menulis ulang semua baris sebagai `item`, tanpa `qty`, `unit_price`, dan jenis baris. Fungsi ini juga tidak menolak transaksi hasil scan | Tidak ada sekarang. **Sedang di Fase 4.** Terbukti: setelah diubah, qty 2 dan harga satuan 10.000 hilang, dan baris PB1 berubah dari `tax` jadi `item` | Putuskan cara mengubah transaksi hasil scan sebelum Fase 4        |
| G3 | Saat mengubah transaksi, merchant atau catatan yang tidak dikirim akan terhapus                                                                                          | Rendah. Sesuai desain, tapi mudah terlewat                                                                                                             | Form Ubah di Bagian 3 selalu mengirim semua isian, dan ada tesnya |
| G4 | Dua perangkat yang bersamaan mengarsipkan dua kategori pengeluaran terakhir sama-sama lolos. Terbukti dengan dua sesi bersamaan: tersisa 0 kategori pengeluaran aktif    | Rendah. Satu pengguna, jarang terjadi. Gate Scan terkunci sampai user membuat atau memulihkan kategori                                                 | Catat saja                                                        |
| G5 | Pengisian `is_primary` dan `opening_balance_at` untuk dompet lama tidak punya tes                                                                                        | Tidak ada. Data di cloud masih kosong                                                                                                                  | Tidak perlu tindakan                                              |

## 7. Hasil 19 Desember 2026

Dijalankan di Mac ini dengan Supabase CLI 3.7.0 dan Postgres 17 lokal.

| Tes       | Hasil                                                                       |
| --------- | --------------------------------------------------------------------------- |
| A1        | Lolos, kedua migrasi terpasang tanpa error                                  |
| A2        | Lolos, `Files=6, Tests=176`, `Result: PASS`                                 |
| A3, A4    | Lolos, 82 dan 11                                                            |
| B1 – B17  | Lolos, 55 `LOLOS`, 0 `GAGAL`; tidak ada data uji yang tertinggal            |
| Uji rusak | Rumus saldo dirusak lalu dipulihkan: skenario B menangkapnya, A2 tidak (G1) |

## 8. Kriteria selesai

- [x] A1 dan A2 lolos di Mac ini.
- [x] A3 dan A4 lolos.
- [x] B1 sampai B17: 55 `LOLOS`, 0 `GAGAL`.
- [x] Cloud sama dengan repo dan menolak akses tanpa login.
- [ ] G1 ditutup dengan tes otomatis.

Lolos plan ini berarti database siap dipakai Bagian 2. Tes di HP/emulator baru ada setelah kode
Bagian 2 dibuat.
