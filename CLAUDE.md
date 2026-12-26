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
| D2 | Kategori biaya admin transfer (2026-12-23) | **Kategori tetap**: dipilih sekali, dipakai otomatis untuk biaya admin berikutnya, tetap bisa diganti di layar Periksa |
| D6 | Nomor rekening penerima (2026-12-23) | **Disamarkan**: hanya 4 digit terakhir yang disimpan; nama penerima lengkap |
| D8 | Bukti transfer yang diterima dari orang lain (2026-12-23) | **Dicatat manual**; scan hanya untuk uang keluar dan pindah dana |
| — | Contoh bukti asli untuk Fase 5 (2026-12-23) | User punya m-BCA, myBCA, dan QRIS. KlikBCA belum ada contoh asli |
| — | Model AI untuk Fase 4 (2026-12-23) | Groq Qwen 3.8 27B dulu. Target D7 diukur di akhir Fase 4 dengan minimal 10 struk asli; bila kurang, model diganti lewat `EXTRACT_MODEL` |
| — | Mulai Fase 5 sebelum D7 diukur (2026-12-23) | Ya, atas permintaan user. Akurasi struk **belum diukur**: belum ada struk asli yang tersimpan. Diukur dengan `deno task score-scans` begitu ada minimal 10 struk asli yang sudah dikoreksi dan disimpan |
| — | Layar Periksa struk (2026-12-23) | Layar khusus struk. Semua nilai dari AI bisa diubah, dan total yang dibayar user jadi patokan. Bila angka tidak cocok: perbaiki angkanya, atau "Pakai total ini" (selisih dibagi ke tiap barang). Lihat `docs/superpowers/specs/2026-12-23-fase-4-scan-struk-design.md` |
| — | Layar Periksa bukti (2026-12-23) | Layar sendiri untuk bukti BCA dan QRIS. Semua nilai yang disimpan bisa diubah, satu kategori per bukti (dipecah lewat Riwayat), biaya admin jadi pengeluaran terpisah yang ikut terhapus bersama transfernya. Menu Bagikan memakai penghubung sendiri, bukan `receive_sharing_intent`. Lihat `docs/superpowers/specs/2026-12-23-fase-5-bukti-bca-qris-design.md` |
| — | Fase 5 ditutup, lanjut ke Fase 6 (2026-12-24) | Ya, atas permintaan user. Masih terbuka: nomor referensi m-BCA sering tidak terbaca (3 dari 4 bukti asli), jadi bukti itu hanya diberi peringatan saat discan dua kali; myBCA dan QRIS belum discan dengan bukti asli. Lihat PLAN.md Bagian 10, Fase 5 |
| — | Masa budget (2026-12-24) | **Diisi tiap bulan**: setiap bulan mulai kosong |
| — | Tingkat budget (2026-12-24) | **Kategori induk saja**; pengeluaran sub-kategori ikut dihitung ke induknya |
| — | Cadangan data (2026-12-24) | **Ekspor CSV di aplikasi**; tanpa skrip `pg_dump` |
| — | Rilis Android (2026-12-24) | Dipasang lewat **kabel USB dari laptop** (`adb install`), tanpa akun pengembang. Sejak 30 September 2026 Google mewajibkan aplikasi terdaftar untuk pemasangan biasa di Indonesia; pemasangan lewat ADB tidak berubah (developer.android.com/developer-verification) |
| — | Kunci rilis (2026-12-24) | Di `~/DanaSense-Kunci`, di luar repo, dibuat user lewat `tools/release/make-key.sh`; kata sandinya juga tersimpan di `key.properties` di folder itu. Pembaruan selalu dengan `adb install -r`. Satu APK untuk semua jenis HP. Login tidak ikut cadangan Android atau pindah HP |
| — | Letak Laporan (2026-12-24) | Dibuka dari kartu "Pengeluaran bulan ini" di Beranda; menu bawah tetap empat. "Salin dari bulan lalu" untuk budget hanya bekerja kalau ditekan. Lihat `docs/superpowers/specs/2026-12-24-fase-6-budget-laporan-rilis-design.md` |
| — | Ground truth dataset eval | Claude membuat draf JSON dari gambar, user memeriksa dan mengoreksi |
| — | `GEMINI_API_KEY` / `GROQ_API_KEY` untuk eval lokal | Hanya env var sementara di shell saat menjalankan eval; tidak ditulis ke file, repo, atau log |
| — | Pembaca dokumen (mengganti PLAN.md §2, 2026-12-18) | Model gratis: Gemini Flash-Lite (`gemini-3.5-flash-lite`) dan Groq Qwen 3.8 27B (`groq/qwen/qwen3.8-27b`) dibandingkan lewat eval; yang lolos D7 dipakai. Dipilih lewat secret `EXTRACT_MODEL` (format `[provider/]model[:level]`) |
| — | Tier API (2026-12-18) | Tier gratis (Gemini & Groq). Data tier gratis Gemini dipakai Google untuk meningkatkan produk; Groq menyatakan tidak melatih model dengan data API. Lihat `docs/superpowers/specs/2026-12-18-free-ai-providers-design.md` |
| — | Temperature Groq Qwen (2026-12-19) | Tetap `0` untuk eval (hasil bisa diulang), walau kartu model Groq/Qwen menyarankan ±0,7 untuk mode tanpa berpikir. Ditinjau lagi kalau eval menunjukkan jawaban berulang atau terpotong |
| — | Mode desktop / layar lebar (2026-12-19) | Ditunda sampai setelah v1 (Fase 6), hanya untuk melihat catatan keuangan dan grafik pengeluaran bulan ini per kategori; bentuk (web/desktop) diputuskan nanti. Mulai Fase 3, isi layar dibatasi lebar maksimum ±720 dp |
| — | Simpan ulang transaksi (2026-12-20) | Tidak boleh mencatat dua kali: aplikasi mengirim ID transaksi (`p_id`) dan database memperbarui transaksi yang sudah ada |
| — | Tampilan (2026-12-20) | Desain v3: latar polos, kartu putih padat, kartu saldo hitam dengan tombol Tambah hijau, Plus Jakarta Sans, pil hitam untuk pilihan aktif, kaca hanya di lapisan navigasi; terang/gelap ikut HP; nominal pengeluaran merah (2026-12-21). Lihat `docs/superpowers/specs/2026-12-20-desain-ui-v3-design.md` |
| — | Ikon aplikasi (2026-12-23) | Dompet putih dengan kartu hijau di atas hitam, tanpa simbol mata uang dan tanpa huruf; ada versi satu warna untuk ikon bertema Android 13+. Hanya ikon peluncur Android; ikon di dalam aplikasi tidak diubah |
| — | Versi web untuk portofolio (2026-12-26) | **Demo tanpa login** dengan data contoh di GitHub Pages; hasil scan di demo sudah disiapkan dan ditulis jelas begitu. Login asli di web dan mode layar lebar tetap ditunda. Claude minta izin sebelum demo dibuat online. Lihat `docs/superpowers/specs/2026-12-26-demo-web-portofolio-design.md` |

Semua keputusan terbuka di PLAN.md Bagian 3 sudah dijawab.

## Struktur

- `app/` — Flutter (Dart 3). Material diimpor dari `package:material_ui/material_ui.dart` (Flutter 3.50+).
- `app/lib/core/` — format rupiah, tanggal, pesan error Bahasa Indonesia (`errors.dart`), dan `ContentWidth` (batas lebar isi layar).
- `app/lib/core/theme/` — tema terang/gelap dari token desain v3 (`AppColors`, `AppTypography`, `buildAppTheme`).
- `app/lib/core/widgets/glass/` — komponen kaca: permukaan kaca, menu kaca, halaman bergaya lembar, kepala judul besar. Menu bawah ada di `app/lib/app/floating_tab_bar.dart`.
- `app/lib/core/widgets/solid/` — komponen padat: permukaan padat, kotak daftar, baris "Diarsipkan", tombol bulat, chip filter, segmented, sel form.
- `app/assets/fonts/plus_jakarta_sans/` — Plus Jakarta Sans 2.7.1 (Tokotype), lisensi SIL OFL 1.1.
- `app/lib/features/` — fitur per folder: auth, onboarding, wallets, categories, home, transactions, scan, budgets, reports, export.
- `app/lib/features/reports/` — Laporan. `domain/month_report.dart` berisi semua hitungan (sisa budget, sub-kategori ke induk, persen, tren) tanpa Flutter; `application/report_data.dart` dipakai bersama oleh Beranda dan Laporan, supaya angkanya tidak pernah berbeda. Grafik digambar dengan kotak biasa, tanpa paket.
- `app/lib/features/budgets/` — simpan, hapus, dan salin budget; tampilan Budget dan lembar isinya.
- `app/lib/features/scan/` — scan struk, bukti BCA, dan bukti QRIS. `domain/receipt_draft.dart` dan `domain/proof_draft.dart` berisi aturan layar Periksa (selisih, pembagian ke tiap barang, status transfer, biaya admin, isi yang disimpan) tanpa Flutter; `data/` berisi kamera/galeri, foto dari menu Bagikan, dan panggilan ke server; `presentation/scan_screen.dart` berisi semua keadaan layar Scan. Foto hanya ada di memori.
- `app/lib/features/export/` — ekspor CSV dari menu Akun. `domain/transactions_csv.dart` menyusun isi berkas tanpa Flutter; `application/csv_export.dart` membaca, menyusun, lalu menyimpan. Pembacaan lengkap atau gagal: `listAll` di repositori transaksi.
- Simpan berkas (Android) — `CsvSaver.kt` (channel `com.danasense.app/export`) membuka layar simpan Android dan menulis langsung ke berkas pilihan user. Tanpa salinan sementara dan tanpa log; berkas yang belum lengkap dihapus.
- Menu Bagikan (Android) — `MainActivity.kt` menerima gambar (channel `com.danasense.app/share`), `features/scan/data/shared_photo_source.dart` memperkecilnya, dan `app/lib/app/shared_photo_gate.dart` membuka layar Scan. Tanpa berkas dan tanpa log.
- `app/lib/demo/` — demo web untuk portofolio: aplikasi yang sama dengan data karangan di memori, tanpa login, server, atau AI. Aturan database ditulis ulang di sini dengan kode galat `DSxxx` yang sama, jadi perubahan aturan di migrasi harus diikuti di sini. `demo_seed.dart` berisi data enam bulan yang mengikuti hari ini; `prepared_scans.dart` berisi tiga contoh scan. Hanya `main_demo.dart` yang memakainya (dijaga `test/app/demo_boundary_test.dart`), jadi aplikasi Android tidak berisi kode ini.
- `app/lib/app/demo_mode.dart` — `demoModeProvider`: `null` di aplikasi biasa. Layar bersama hanya bertanya ke sini.
- `app/web/` — halaman pembungkus demo: layar pembuka, aturan keamanan (CSP) yang melarang hubungan ke luar, ikon, dan gambar pratinjau link.
- `tools/demo/` — `build.sh` membuat demo, `check.js` mencobanya di browser sungguhan, `images.js` menggambar ulang ikon dan gambar pratinjau.
- `.github/workflows/demo.yml` — setiap perubahan di `main`: tes aplikasi, lalu demo dipasang ke GitHub Pages. Tidak menyentuh `supabase/` atau rilis Android.
- `supabase/migrations/` — skema Postgres + RLS.
- `supabase/tests/database/` — tes pgTAP (RLS, constraint, aturan Fase 3: `wallets`, `categories`, `transactions`, `transaction_rpc`, `balances`, simpan struk Fase 4: `receipt_rpc`, simpan bukti Fase 5: `proof_rpc`, dan budget serta laporan Fase 6: `reports`).
- Schema Postgres `private` — helper untuk RPC transaksi; tidak diekspos lewat API.
- `supabase/functions/extract-document/` — Edge Function pembaca struk dan bukti (Deno). `index.ts` menyambungkan login, rahasia, dan log; `handler.ts` berisi semua aturan (gate, batas harian, kode galat); `store.ts` akses database sebagai user (RLS, tanpa service role); `mask.ts` menyamarkan nomor rekening. Schema, prompt, normalisasi, validasi, serta klien Gemini dan Groq dipakai bersama oleh eval.
- `tools/eval/` — evaluasi akurasi model AI (`dataset/` dan `out/` di-.gitignore: data pribadi).
- `tools/release/make-key.sh` — membuat kunci rilis Android di `~/DanaSense-Kunci` (di luar repo). Hanya user yang menjalankannya. Isi folder itu, terutama `key.properties`, tidak boleh dibuka, dicetak, atau disalin oleh Claude.
- Penandatanganan rilis — `app/android/app/build.gradle.kts` membaca `~/DanaSense-Kunci/key.properties`. Tanpa kunci itu build rilis berhenti; kunci debug tidak pernah dipakai untuk rilis. Cadangan Android dimatikan di manifest dan `res/xml/data_extraction_rules.xml`.
- `docs/` — panduan setup dan rilis (`RILIS-ANDROID.md`).

Kode error database `DSxxx` tercantum di header migrasi Fase 3 dan Fase 6, dan PLAN.md §6 (aplikasi menerjemahkannya ke Bahasa Indonesia).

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

```bash
# Rilis Android ke HP user (lihat docs/RILIS-ANDROID.md), dari app/
flutter build apk --release --dart-define-from-file=env/dev.json
adb -d install -r build/app/outputs/flutter-apk/app-release.apk   # jangan flutter install / flutter run ke HP: login hilang
# Uji build rilis tanpa kunci asli: --android-project-arg releaseKeyProperties=<berkas key.properties lain>
```

```bash
# Demo web, dari root repo
tools/demo/build.sh                                                    # hasilnya di app/build/web
NODE_PATH=$(npm root -g) node tools/demo/check.js <folder gambar>      # sekitar 1 menit, harus berakhir dengan OK (butuh Playwright)
```

Migrasi ke cloud: versi file migrasi lokal harus sama dengan versi yang tercatat di proyek cloud (`supabase migration list`).
