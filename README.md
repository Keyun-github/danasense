# DanaSense

DanaSense is a personal finance app for Indonesia, built with Flutter and Supabase: it keeps several wallets, reads receipts and BCA or QRIS payment proofs with AI, and shows budgets and reports.

**[Coba demonya di browser](https://keyun-github.github.io/danasense/)**. Tanpa login, dengan data karangan. Di demo, hasil scan sudah disiapkan; di aplikasi Android, foto struk atau bukti dibaca oleh AI.

<p>
  <img src="docs/images/beranda.png" width="250" alt="Beranda: total saldo, pengeluaran bulan ini, dan daftar dompet">
  <img src="docs/images/laporan.png" width="250" alt="Laporan: grafik pengeluaran per kategori">
  <img src="docs/images/periksa-struk.png" width="250" alt="Periksa struk: barang hasil scan sebelum disimpan">
</p>

## Fitur

- **Dompet**: rekening bank, e-wallet, dan tunai, dengan saldo yang selalu dihitung dari transaksinya.
- **Transaksi**: pengeluaran, pemasukan, dan pindah dana. Satu transaksi bisa dibagi ke beberapa kategori.
- **Scan**: struk belanja, bukti transfer BCA, dan bukti QRIS. Hasil AI selalu diperiksa dulu sebelum disimpan, dan nomor rekening disamarkan.
- **Budget dan laporan**: budget per kategori tiap bulan, pengeluaran per kategori, dan tren enam bulan.
- **Ekspor CSV**: semua transaksi dalam satu berkas untuk Excel atau Google Sheets.

## Teknologi

- **Aplikasi**: Flutter (Dart), Riverpod, go_router. Android dulu, iOS menyusul.
- **Server**: Supabase. Postgres dengan RLS, sehingga setiap user hanya bisa membaca datanya sendiri, dan login Google.
- **Pembaca dokumen**: Supabase Edge Function (Deno) dengan model gratis dari Google Gemini atau Groq.
- **Tes**: tes aplikasi (Flutter), database (pgTAP), dan pembaca dokumen (Deno).

## Struktur repo

| Folder | Isi |
| --- | --- |
| `PLAN.md` | Spesifikasi lengkap dan roadmap per fase |
| `CLAUDE.md` | Aturan kerja + keputusan yang sudah diambil |
| `app/` | Aplikasi Flutter; demo web ada di `app/lib/demo/` dan `app/web/` |
| `supabase/` | Migrasi Postgres, RLS, tes database (pgTAP), dan kode ekstraksi dokumen (`functions/extract-document/`) |
| `tools/demo/` | Membuat demo web dan mengeceknya di browser |
| `tools/eval/` | Evaluasi akurasi model AI ([panduan](tools/eval/README.md)) |
| `tools/release/` | Pembuat kunci rilis Android |
| `.github/workflows/` | Tes otomatis, lalu memasang demo web |
| `docs/` | Panduan: [Google Sign-In](docs/SETUP-GOOGLE-SIGN-IN.md), [rilis Android](docs/RILIS-ANDROID.md) |

## Status

| Fase | Status |
| --- | --- |
| 1. Fondasi: login Google, skema database, RLS | Selesai |
| 2. Evaluasi model AI | Alatnya selesai; akurasi belum diukur |
| 3. Dompet, kategori, transaksi | Selesai |
| 4. Scan struk | Berjalan; akurasi pada struk asli belum diukur |
| 5. Bukti BCA dan QRIS | Berjalan; nomor referensi m-BCA sering tidak terbaca, dan myBCA, KlikBCA, serta QRIS belum dicoba dengan bukti asli |
| 6. Budget, laporan, ekspor CSV, rilis Android | Fiturnya selesai; rilis Android belum ditutup |
