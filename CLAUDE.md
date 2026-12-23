# CLAUDE.md — aturan kerja DanaSense

Spesifikasi lengkap ada di `PLAN.md`. Baca dulu sebelum mengubah kode.

## Aturan

1. Kerjakan **satu fase** dalam satu waktu (Roadmap di PLAN.md Bagian 10). Di akhir fase: jalankan semua tes, ringkas hasilnya, dan minta konfirmasi user sebelum lanjut.
2. **Keputusan terbuka (PLAN.md Bagian 3) wajib ditanyakan ke user** tepat sebelum fase yang membutuhkannya. Jangan membuat asumsi sendiri. Ini juga berlaku untuk hal lain yang belum diputuskan.
3. Tulis tes bersama kode. Jangan tandai tugas selesai kalau ada tes yang gagal.
4. Semua perubahan skema lewat **file migrasi baru** di `supabase/migrations/`. Jangan mengubah migrasi yang sudah diterapkan.
5. Uang selalu `int` (Dart) / `bigint` (Postgres) dalam rupiah. Jangan pakai `double`.
6. Teks UI dalam Bahasa Indonesia. Kode, nama variabel, dan komentar boleh dalam Bahasa Inggris.
7. Kalau dokumentasi library/API berbeda dari PLAN.md (nama model Gemini/Groq, field schema, versi paket), ikuti dokumentasi terbaru dan laporkan perbedaannya ke user.
8. Rahasia (`GEMINI_API_KEY`, `GROQ_API_KEY`, service role key) hanya di Supabase secrets. Tidak boleh ada di aplikasi, repo, atau log. Aplikasi hanya memakai publishable key.

## Keputusan yang sudah dijawab user

| No | Keputusan | Jawaban |
| --- | --- | --- |
| D4 | Metode login | Google Sign-In, alur **native** (`google_sign_in` 7.x + `signInWithIdToken`) |
| — | Proyek Supabase | `danasense` (ref `garqbvufnqrkafldkpde`), region Singapore |
| — | applicationId / bundle id | `com.danasense.app`, nama tampilan "DanaSense" |
| — | Alur git | Commit langsung ke branch `development` |
| D7 | Target akurasi sebelum UI scan | Total benar ≥ 98% dokumen, F1 item (nama + amount) ≥ 90% |
| D3 | Gate scan juga wajib minimal 1 dompet? (2026-12-19) | **Ya**: scan terkunci sampai ada minimal 1 dompet aktif, dengan ajakan "Buat dompet dulu", sama seperti gate kategori |
| D5 | Isi template kategori (2026-12-19) | Pengeluaran: Makan & Minum (Makan di luar, Jajan & kopi, Belanja dapur); Transportasi (Bensin, Ojol & taksi, Parkir & tol); Belanja (Kebutuhan rumah, Pakaian, Perawatan diri); Tagihan (Listrik, Air, Internet & pulsa); Kesehatan; Hiburan; Pendidikan; Lain-lain. Pemasukan: Gaji; Bonus; Pemasukan lain. Ditampilkan belum dicentang |
| D1 | Pajak, service, dan diskon pada struk (2026-12-23) | Dibagi proporsional ke tiap barang; jumlah baris selalu tepat sama dengan total yang dibayar |
| — | Model AI untuk Fase 4 (2026-12-23) | Groq Qwen 3.8 27B dulu. Target D7 diukur di akhir Fase 4 dengan minimal 10 struk asli; bila kurang, model diganti lewat `EXTRACT_MODEL` |
| — | Layar Periksa struk (2026-12-23) | Layar khusus struk. Semua nilai dari AI bisa diubah, dan total yang dibayar user jadi patokan. Bila angka tidak cocok: perbaiki angkanya, atau "Pakai total ini" (selisih dibagi ke tiap barang). Lihat `docs/superpowers/specs/2026-12-23-fase-4-scan-struk-design.md` |
| — | Ground truth dataset eval | Claude membuat draf JSON dari gambar, user memeriksa dan mengoreksi |
| — | `GEMINI_API_KEY` / `GROQ_API_KEY` untuk eval lokal | Hanya env var sementara di shell saat menjalankan eval; tidak ditulis ke file, repo, atau log |
| — | Pembaca dokumen (mengganti PLAN.md §2, 2026-12-18) | Model gratis: Gemini Flash-Lite (`gemini-3.5-flash-lite`) dan Groq Qwen 3.8 27B (`groq/qwen/qwen3.8-27b`) dibandingkan lewat eval; yang lolos D7 dipakai. Dipilih lewat secret `EXTRACT_MODEL` (format `[provider/]model[:level]`) |
| — | Tier API (2026-12-18) | Tier gratis (Gemini & Groq). Data tier gratis Gemini dipakai Google untuk meningkatkan produk; Groq menyatakan tidak melatih model dengan data API. Lihat `docs/superpowers/specs/2026-12-18-free-ai-providers-design.md` |
| — | Temperature Groq Qwen (2026-12-19) | Tetap `0` untuk eval (hasil bisa diulang), walau kartu model Groq/Qwen menyarankan ±0,7 untuk mode tanpa berpikir. Ditinjau lagi kalau eval menunjukkan jawaban berulang atau terpotong |
| — | Mode desktop / layar lebar (2026-12-19) | Ditunda sampai setelah v1 (Fase 6), hanya untuk melihat catatan keuangan dan grafik pengeluaran bulan ini per kategori; bentuk (web/desktop) diputuskan nanti. Mulai Fase 3, isi layar dibatasi lebar maksimum ±720 dp |
| — | Simpan ulang transaksi (2026-12-20) | Tidak boleh mencatat dua kali: aplikasi mengirim ID transaksi (`p_id`) dan database memperbarui transaksi yang sudah ada |
| — | Tampilan (2026-12-20) | Desain v3: latar polos, kartu putih padat, kartu saldo hitam dengan tombol Tambah hijau, Plus Jakarta Sans, pil hitam untuk pilihan aktif, kaca hanya di lapisan navigasi; terang/gelap ikut HP; nominal pengeluaran merah (2026-12-21). Lihat `docs/superpowers/specs/2026-12-20-desain-ui-v3-design.md` |
| — | Ikon aplikasi (2026-12-23) | Dompet putih dengan kartu hijau di atas hitam, tanpa simbol mata uang dan tanpa huruf; ada versi satu warna untuk ikon bertema Android 13+. Hanya ikon peluncur Android; ikon di dalam aplikasi tidak diubah |

D2, D6, D8 belum dijawab.

## Struktur

- `app/` — Flutter (Dart 3). Material diimpor dari `package:material_ui/material_ui.dart` (Flutter 3.50+).
- `app/lib/core/` — format rupiah, tanggal, pesan error Bahasa Indonesia (`errors.dart`), dan `ContentWidth` (batas lebar isi layar).
- `app/lib/core/theme/` — tema terang/gelap dari token desain v3 (`AppColors`, `AppTypography`, `buildAppTheme`).
- `app/lib/core/widgets/glass/` — komponen kaca: permukaan kaca, menu kaca, halaman bergaya lembar, kepala judul besar. Menu bawah ada di `app/lib/app/floating_tab_bar.dart`.
- `app/lib/core/widgets/solid/` — komponen padat: permukaan padat, kotak daftar, baris "Diarsipkan", tombol bulat, chip filter, segmented, sel form.
- `app/assets/fonts/plus_jakarta_sans/` — Plus Jakarta Sans 2.7.1 (Tokotype), lisensi SIL OFL 1.1.
- `app/lib/features/` — fitur per folder: auth, onboarding, wallets, categories, home, transactions, scan.
- `app/lib/features/scan/` — scan struk. `domain/receipt_draft.dart` berisi aturan layar Periksa (selisih, pembagian ke tiap barang, isi yang disimpan) tanpa Flutter; `data/` berisi kamera/galeri dan panggilan ke server; `presentation/scan_screen.dart` berisi empat keadaan layar Scan. Foto hanya ada di memori.
- `supabase/migrations/` — skema Postgres + RLS.
- `supabase/tests/database/` — tes pgTAP (RLS, constraint, aturan Fase 3: `wallets`, `categories`, `transactions`, `transaction_rpc`, `balances`, dan simpan struk Fase 4: `receipt_rpc`).
- Schema Postgres `private` — helper untuk RPC transaksi; tidak diekspos lewat API.
- `supabase/functions/extract-document/` — Edge Function pembaca struk (Deno). `index.ts` menyambungkan login, rahasia, dan log; `handler.ts` berisi semua aturan (gate, batas harian, kode galat); `store.ts` akses database sebagai user (RLS, tanpa service role). Schema, prompt, normalisasi, validasi, serta klien Gemini dan Groq dipakai bersama oleh eval.
- `tools/eval/` — evaluasi akurasi model AI (`dataset/` dan `out/` di-.gitignore: data pribadi).
- `docs/` — panduan setup.

Kode error database `DSxxx` tercantum di header migrasi Fase 3 dan PLAN.md §6 (aplikasi menerjemahkannya ke Bahasa Indonesia).

## Perintah

```bash
# Aplikasi
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # setelah mengubah model freezed
flutter analyze
flutter test
flutter run --dart-define-from-file=env/dev.json   # salin env/example.json -> env/dev.json

# Database lokal (butuh Docker)
supabase db start          # menerapkan migrasi
supabase test db           # menjalankan tes pgTAP
supabase db reset          # ulang dari nol
```

```bash
# Deno (Edge Function + eval), dari root repo
deno task test             # tes unit TypeScript
deno task eval -- --help   # evaluasi model (butuh GEMINI_API_KEY dan/atau GROQ_API_KEY di env)
deno task score-scans      # akurasi dari struk yang disimpan (tools/eval/out/scans.json)
```

Migrasi ke cloud: versi file migrasi lokal harus sama dengan versi yang tercatat di proyek cloud (`supabase migration list`).
