# Desain Fase 3: Pencatatan manual

Tanggal: 2026-12-19 · Status: disetujui user (2026-12-19) · Ukuran: proyek (3 bagian)

Dasar: `PLAN.md` (Bagian 6, 7A, 7E, 9, 10 Fase 3), `CLAUDE.md`, keputusan D3 dan D5 (2026-12-19),
dan percakapan 19 Desember 2026.

## 1. Tujuan dan alasan

Fase 3 membuat DanaSense bisa dipakai tanpa AI: user mencatat pengeluaran, pemasukan, dan pindah
dana secara manual, mengelola dompet dan kategori, dan melihat saldo serta riwayat. Semua fase
berikutnya berdiri di atas ini: scan (Fase 4) dan bukti BCA/QRIS (Fase 5) memakai penyimpanan
transaksi, dompet, dan kategori yang sama; laporan dan budget (Fase 6) membaca data yang sama.

Pengguna: satu orang (pemilik), Android dulu. Dompet utamanya BCA; satu belanja hampir selalu
dibayar dari satu dompet.

## 2. Sasaran

1. **Onboarding** saat login pertama: buat dompet pertama, lalu pilih kategori (template D5, belum
   dicentang) dan/atau buat sendiri. "Lanjut" aktif hanya bila ada ≥ 1 kategori pengeluaran aktif.
2. **Gate Scan** (D3 + PLAN 7A): tombol Scan terkunci dengan ajakan "Buat dompet dulu" bila tidak ada
   dompet aktif, atau "Buat kategori dulu" bila tidak ada kategori pengeluaran aktif. Bila keduanya
   ada, Scan menampilkan "Segera hadir" (fitur scan dibuat di Fase 4).
3. **Dompet**: buat/ubah (nama, jenis, saldo awal **per tanggal**), arsip/pulihkan, hapus bila belum pernah dipakai,
   **dompet utama**, saldo dihitung otomatis.
4. **Kategori**: pohon induk > sub (maks. 2 level, sudah dijaga di Fase 1), buat/ubah, ikon dan warna
   dari pilihan yang disediakan, urutan, arsip/pulihkan, hapus bila belum dipakai, tambah dari
   template D5.
5. **Tambah transaksi**: tab Pengeluaran, Pemasukan, Pindah dana. Pengeluaran/pemasukan bisa dipecah
   ke beberapa baris dengan kategori masing-masing (split).
6. **Riwayat**: daftar per tanggal, filter bulan/dompet/kategori, ubah, hapus.
7. **Beranda**: total saldo, saldo per dompet, total pengeluaran bulan ini, tombol Tambah dan Scan.
8. **Ganti dompet sumber** sebuah transaksi kapan saja (saat menambah dan lewat Riwayat); saldo kedua
   dompet menyesuaikan otomatis.
9. Isi setiap layar dibatasi lebar maksimum ±720 dp dan diletakkan di tengah (keputusan 2026-12-19).

## 3. Bukan sasaran Fase 3

- Scan, layar Periksa hasil AI, Edge Function (Fase 4); bukti BCA/QRIS, biaya admin transfer (D2),
  menu Bagikan (Fase 5).
- Budget, grafik, ekspor CSV (Fase 6). Beranda hanya menampilkan **angka** pengeluaran bulan ini.
- Satu transaksi dibayar dari beberapa dompet. Pembayaran campuran dicatat sebagai dua transaksi
  (user: jarang terjadi).
- Mode layar lebar/desktop (setelah v1), mode offline, pencarian teks, transaksi berulang, mata uang
  selain rupiah.
- Mengubah **jenis** transaksi yang sudah tersimpan (pengeluaran ↔ pemasukan ↔ pindah dana). Untuk
  itu: hapus lalu catat ulang.

## 4. Anti-sasaran (gagal walau secara teknis jalan)

- Saldo dompet salah, atau berbeda antara Beranda, layar Dompet, dan pilihan dompet di form.
- Transaksi tersimpan setengah (header tanpa baris, atau total ≠ jumlah baris).
- Kategori pengeluaran aktif terakhir bisa hilang, sehingga gate rusak.
- Data user lain terlihat atau bisa diubah (fungsi dan view baru juga harus tunduk RLS).
- Uang memakai `double` di Dart atau desimal di Postgres.
- Teks UI dalam bahasa Inggris.

## 5. Batasan

- Semua aturan `CLAUDE.md`: uang `int`/`bigint` rupiah; UI Bahasa Indonesia; perubahan skema hanya
  lewat migrasi **baru** (migrasi Fase 1 tidak diubah); tes ditulis bersama kode.
- RLS di semua tabel; fungsi dan view baru `security invoker`, view dengan `security_invoker = true`.
- Stack yang sudah ada di `app/`: Flutter (Material dari `package:material_ui/material_ui.dart`),
  `flutter_riverpod` 3, `go_router` 18, `supabase_flutter` 2, `intl`. PLAN juga menetapkan `freezed` +
  `json_serializable` untuk model data. Versi paket mengikuti dokumentasi terbaru (aturan 7).
- Format uang `Rp25.000` (locale `id_ID`, tanpa desimal).
- Migrasi diterapkan ke proyek cloud (`danasense`) **hanya setelah user mengizinkan**; versi file
  migrasi lokal harus sama dengan yang tercatat di cloud. Waktunya: setelah tes Bagian 1 lolos, minta
  izin dan terapkan, supaya user bisa mencoba Bagian 2 dan 3 di HP. Perbaikan sesudahnya lewat migrasi
  baru (keputusan pembangun 2026-12-19).

## 6. Pendekatan

**Urutan kerja (dipilih).** Tiga bagian berurutan, masing-masing dengan plan, tes, dan push sendiri
ke `development`:

1. Aturan database + RPC + view + tes pgTAP.
2. Onboarding, Dompet, Kategori, gate Scan.
3. Tambah transaksi, Riwayat, Beranda.

Alternatif yang ditolak: (a) semuanya sekaligus: kesalahan aturan database baru ketahuan setelah
layar jadi, perbaikan lebih mahal; (b) irisan vertikal per fitur (dompet ujung-ke-ujung, lalu
kategori, lalu transaksi): migrasi jadi terpecah-pecah dan aturan lintas tabel (total = baris,
kategori sesuai jenis) tetap harus menunggu bagian transaksi. User setuju dengan urutan ini.

**Saldo dompet (dipilih): dihitung dari transaksi** lewat view, bukan kolom saldo yang di-update
trigger. Saldo tidak bisa "melenceng" dari transaksinya, dan mengganti dompet sebuah transaksi otomatis
memindahkan efeknya. Data satu orang kecil, jadi biaya hitung tidak masalah.

**Dompet per transaksi (dipilih): satu dompet.** Alternatif "beberapa dompet per transaksi" ditolak:
mengubah tabel, form, dan rumus saldo untuk kasus yang jarang (user).

**Pilihan awal dompet di form (dipilih): dompet utama** yang ditandai user, bukan "terakhir dipakai"
(user: BCA dompet utama).

**Arti saldo awal (dipilih user): saldo per tanggal.** User mengisi saldo yang ia lihat saat membuat
dompet; transaksi sebelum waktu itu tetap tercatat tetapi tidak mengubah saldo. Alternatif yang ditolak:
(b) saldo awal = saldo sebelum transaksi pertama, sehingga user harus mencari saldo lama di mutasi
bila ingin mencatat transaksi mundur; (c) tidak mencatat transaksi lama sama sekali.

## 7. Desain

### 7.1 Bagian 1 — Database (satu migrasi baru + tes pgTAP)

**Dompet utama**

- Kolom baru `wallets.is_primary boolean not null default false`, unik per user bila `true`
  (partial unique index).
- Dompet aktif pertama seorang user otomatis jadi utama. Fungsi `set_primary_wallet(wallet_id)`
  memindahkan tanda utama secara atomik.
- Dompet utama tidak boleh diarsipkan atau dihapus; dompet arsip tidak boleh jadi utama. Akibatnya,
  setelah onboarding selalu ada ≥ 1 dompet aktif.

**Dompet**

- Kolom baru `wallets.opening_balance_at timestamptz not null default now()`: waktu saat saldo awal
  berlaku. Transaksi dengan `occurred_at` sebelum waktu ini tidak dihitung ke saldo dompet itu, tetapi
  tetap muncul di Riwayat dan ikut total pengeluaran/pemasukan bulanan. Dompet yang sudah ada (bila
  ada) mendapat `created_at`-nya sebagai nilai.
- Dompet yang sudah dipakai transaksi tidak bisa dihapus (FK yang ada sudah menolak), hanya diarsipkan.
- Dompet arsip tidak boleh dipakai untuk transaksi **baru** (sebagai sumber maupun tujuan). Transaksi
  lama yang memakainya tetap utuh dan tetap bisa diubah tanpa mengganti dompetnya.
- Fungsi `has_active_wallet()` (pola sama dengan `has_active_expense_category()`) untuk gate D3.

**Kategori**

- Kategori pengeluaran aktif terakhir tidak bisa diarsipkan atau dihapus (trigger).
- Kategori yang sudah dipakai tidak bisa dihapus (FK yang ada sudah menolak), hanya diarsipkan.
- Mengarsipkan induk ikut mengarsipkan sub-kategorinya. Memulihkan induk tidak otomatis memulihkan
  sub-nya. Sub aktif tidak boleh berada di bawah induk arsip.
- Kategori arsip tidak boleh dipilih untuk baris **baru**. Saat transaksi lama diubah, barisnya boleh
  tetap memakai kategori arsip yang sudah ada di transaksi itu (aturan sama dengan dompet arsip;
  keputusan pembangun 2026-12-19).

**Transaksi**

- Kategori baris harus bertipe sama dengan transaksinya (expense ↔ expense, income ↔ income).
- Pengeluaran/pemasukan: minimal satu baris, dan jumlah `amount` baris = `total_amount`. Dicek dengan
  **deferred constraint trigger** agar header dan baris bisa diinsert dalam satu transaksi DB.
- Pindah dana: tidak punya baris; `total_amount > 0`.
- Baris dari pencatatan manual: `line_kind = 'item'`, `amount > 0`. Aturan tanda baris diskon/pajak
  menunggu D1 (Fase 4) dan **tidak** ditetapkan di database sekarang.
- RPC (security invoker), semuanya atomik:
  - `create_transaction_with_lines(...)`: header + baris. Untuk pengeluaran/pemasukan,
    `total_amount` dihitung dari baris oleh fungsi (klien tidak mengirim total). Untuk pindah dana,
    klien mengirim jumlah.
  - `update_transaction_with_lines(id, ...)`: mengganti header (kecuali jenis) dan seluruh baris.
    Bisa mengganti dompet sumber/tujuan.
  - Hapus transaksi: `delete` biasa lewat RLS; baris ikut terhapus (cascade yang sudah ada).

**View dan fungsi baca** (security invoker, hanya data user sendiri)

- `v_wallet_balances`: per dompet, saldo = saldo awal + pemasukan − pengeluaran − pindah keluar +
  pindah masuk, hanya dari transaksi dengan `occurred_at` ≥ `opening_balance_at` dompet itu. Pindah
  dana dinilai per dompet: bisa terhitung di dompet tujuan tetapi tidak di dompet asal, bila waktunya
  berada di antara kedua `opening_balance_at`. Transaksi bertanggal di masa depan ikut dihitung. Dompet
  arsip tetap punya saldo (ditampilkan di bagian arsip).
- Total pengeluaran dalam rentang waktu (untuk "bulan ini" di Beranda). Rentang bulan dihitung di
  aplikasi dari zona waktu perangkat dan dikirim sebagai rentang `timestamptz`.

**Tes pgTAP** di `supabase/tests/database/` untuk setiap aturan di atas, plus: RPC dan view tidak
membocorkan/menerima data user lain; transaksi dengan total ≠ baris ditolak; pindah dana dengan baris
ditolak; kategori salah jenis ditolak; dompet/kategori arsip ditolak untuk transaksi baru; transaksi
sebelum `opening_balance_at` tidak mengubah saldo; mengganti dompet sebuah transaksi memindahkan
efeknya ke dompet baru.

### 7.2 Bagian 2 — Onboarding, Dompet, Kategori, gate

**Router.** Setelah login: belum ada dompet aktif → layar onboarding dompet; belum ada kategori
pengeluaran aktif → layar onboarding kategori; lengkap → aplikasi. Bila user keluar di tengah
onboarding, saat dibuka lagi ia lanjut di langkah yang belum selesai. Aturan redirect tetap fungsi murni
yang bisa dites, seperti `authRedirect` sekarang.

**Navigasi utama** (usulan): bilah bawah Beranda · Riwayat · Kategori · Dompet, dan tombol Tambah di
Beranda dan Riwayat.

**Layar Dompet.** Daftar dompet aktif dengan saldo dan tanda bintang dompet utama; bagian "Diarsipkan"
yang tertutup secara default. Buat/ubah: nama, jenis (Bank / E-wallet / Tunai / Lainnya), saldo saat ini, dan "per tanggal" (tanggal +
jam, default sekarang; teks bantu: "Isi saldo yang kamu lihat di aplikasi bank/e-wallet saat ini.
Transaksi sebelum waktu ini tidak mengubah saldo.").
Aksi: Jadikan dompet utama, Arsipkan/Pulihkan, Hapus (hanya bila belum dipakai; selain itu tawarkan
Arsipkan). Pesan penolakan dari database diterjemahkan ke kalimat Indonesia yang jelas (mis. "Dompet
utama tidak bisa diarsipkan. Jadikan dompet lain sebagai utama dulu.").

**Layar Kategori.** Tab Pengeluaran / Pemasukan; pohon induk > sub; buat/ubah (nama, induk opsional,
ikon, warna); urutan bisa diatur di antara saudara; Arsipkan/Pulihkan; Hapus (hanya bila belum
dipakai). "Tambah dari template" menampilkan template D5 yang belum ada (nama sama di level yang sama
dianggap sudah ada), belum dicentang.

**Template D5** (dipakai di onboarding dan layar Kategori):

- Pengeluaran: Makan & Minum (Makan di luar, Jajan & kopi, Belanja dapur); Transportasi (Bensin, Ojol
  & taksi, Parkir & tol); Belanja (Kebutuhan rumah, Pakaian, Perawatan diri); Tagihan (Listrik, Air,
  Internet & pulsa); Kesehatan; Hiburan; Pendidikan; Lain-lain.
- Pemasukan: Gaji; Bonus; Pemasukan lain.
- Mencentang sub otomatis ikut mencentang induknya.

**Gate Scan.** Lihat Sasaran 2. Diuji dengan widget test untuk tiga keadaan.

### 7.3 Bagian 3 — Tambah transaksi, Riwayat, Beranda

**Tambah/Ubah transaksi** (satu layar untuk tambah dan ubah):

- Tab Pengeluaran / Pemasukan / Pindah dana (tab tidak bisa diganti saat mengubah).
- Pengeluaran/Pemasukan: tanggal + jam (default sekarang), dompet (default dompet utama; daftar pilihan
  menampilkan saldo tiap dompet aktif), merchant/pihak (opsional), catatan (opsional), lalu baris:
  deskripsi (opsional), kategori (wajib, sesuai jenis; boleh induk atau sub), jumlah (wajib, > 0).
  Mulai dengan satu baris; "+ Tambah baris"; hapus baris (minimal satu). Total = jumlah baris,
  ditampilkan langsung.
- Pindah dana: dari dompet (default utama), ke dompet (dompet aktif lain), jumlah (> 0), tanggal + jam,
  catatan.
- Input uang: hanya angka, diformat `Rp25.000` saat mengetik, disimpan sebagai `int`.
- Simpan nonaktif sampai valid; pesan validasi dalam Bahasa Indonesia.

**Riwayat.** Pemilih bulan (default bulan ini). Transaksi dikelompokkan per tanggal, terbaru di atas.
Baris: merchant atau deskripsi baris pertama, nama kategori (atau "Beberapa kategori"), nama dompet,
jumlah (pengeluaran merah dengan "−", pemasukan hijau dengan "+", pindah dana netral "A → B"). Filter
dompet (sumber atau tujuan) dan kategori (memilih induk ikut menyertakan sub-nya). Ketuk → layar Ubah;
Hapus dengan konfirmasi.

**Beranda.** Total saldo (jumlah saldo dompet aktif), saldo per dompet aktif, total pengeluaran bulan
ini (bulan kalender, zona waktu perangkat), tombol Tambah dan Scan (dengan gate). Tarik untuk
memuat ulang. Tombol Keluar tetap di app bar.

**Semua layar:** isi dibatasi lebar maksimum ±720 dp, di tengah.

### 7.4 Akses data di aplikasi

Satu repository per fitur (dompet, kategori, transaksi) di atas `supabase_flutter`, diekspos lewat
provider Riverpod, dengan fake untuk widget test (pola `FakeAuthRepository` yang sudah ada). Setelah
menyimpan/menghapus, data yang terkait (saldo, riwayat, Beranda) dimuat ulang.

## 8. Pengujian

- **pgTAP** untuk semua aturan database (Bagian 7.1), ditambah tes RLS untuk objek baru.
- **Unit test Dart**: format/parse rupiah, rentang bulan (zona waktu perangkat, pergantian tahun),
  aturan redirect onboarding/gate, terjemahan pesan error database.
- **Widget test**: onboarding (Lanjut aktif hanya dengan kategori pengeluaran), gate Scan tiga keadaan,
  form transaksi (total = baris, Simpan nonaktif saat tidak valid, ganti dompet, pindah dana ke dompet
  yang sama ditolak), batas lebar 720 dp.
- **Lingkungan tes**: Flutter dipasang di container kerja. Tes database dijalankan di Supabase lokal
  bila Docker bisa dinyalakan; bila tidak, di Postgres 16 + pgTAP dengan tiruan kecil skema `auth`
  Supabase (`auth.users`, `auth.uid()`, role `authenticated`). Pemeriksaan akhir tetap di Supabase
  sungguhan sebelum migrasi diterapkan ke cloud (dengan izin user).

## 9. Kriteria selesai Fase 3

Dari PLAN.md: semua jenis transaksi bisa dicatat; saldo dompet benar; kategori pengeluaran terakhir
tidak bisa dihapus; scan terkunci tanpa kategori. Ditambah: scan terkunci tanpa dompet aktif (D3);
transaksi sebelum waktu saldo awal tidak memotong saldo dua kali;
dompet transaksi bisa diganti dan saldo kedua dompet menyesuaikan; dompet utama jadi pilihan awal;
semua tes (pgTAP, `flutter analyze`, `flutter test`, `deno task test`) lolos; user mencoba di HP/emulator
dan mengonfirmasi.

## 10. Diserahkan ke pembangun

Set ikon dan palet warna kategori (beserta default untuk template), tata letak detail tiap layar,
paginasi Riwayat bila perlu, nama fungsi/kolom selain yang disebut di sini, dan susunan file di
`app/lib/features/`.
