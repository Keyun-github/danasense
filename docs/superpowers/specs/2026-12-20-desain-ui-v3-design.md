# Desain tampilan v3: latar polos, kartu padat, kaca di lapisan navigasi

Tanggal: 2026-12-20 · Status: disetujui user (21 Desember 2026, "Setuju susun plan") · Ukuran: proyek (semua layar)

Dasar:
- percakapan 20 Desember 2026, termasuk foto acuan dari user (aplikasi pengingat obat: latar terang
  polos, kartu putih, kartu utama hitam, pil tanggal hitam, huruf tebal, menu bawah hitam dengan
  pil putih);
- mockup v3 di canvas "Mockup DanaSense v3" (https://claude.ai/artifact/NKfnxCNCXCUJsPXXzkVSiw,
  4 layar × terang/gelap), yang disetujui user dengan "Mockup v3 sudah pas";
- dokumen lama `docs/superpowers/specs/2026-12-20-desain-ui-kaca-design.md` (desain kaca v2);
- kode di `development` per commit `29e9a55` (Bagian 1 desain lama sudah dibangun: tema, Inter,
  latar gradasi, komponen kaca, menu bawah kaca, judul besar, Riwayat).

**Dokumen ini menggantikan dokumen lama** untuk semua pekerjaan tampilan berikutnya. Aturan dokumen
lama yang masih berlaku ditulis ulang di sini, jadi builder cukup membaca dokumen ini.

## 1. Tujuan dan alasan

User sudah melihat hasil Bagian 1 dan mockup v2, lalu merasa **latar gradasi masih kurang pas** dan
beberapa bagian desain lain masih perlu diperbaiki. User mengirim foto acuan dan ingin tampilan
diubah ke arah itu, sambil **tetap mempertahankan sebagian Liquid Glass**.

Hasil yang dituju: aplikasi yang terasa rapi, tegas, dan mahal. Latarnya bersih, isinya padat dan
mudah dibaca, ada satu kartu hitam yang menonjol, dan kaca hanya dipakai di lapisan navigasi.

Ini tetap murni pekerjaan tampilan. Fungsi, data, dan alur aplikasi tidak berubah, kecuali
perubahan letak yang sudah dilihat user di mockup (§8.1).

## 2. Sasaran

1. Semua layar memakai bahasa visual v3 (§6): latar polos tanpa gradasi, kartu dan daftar putih
   padat dengan garis tepi tipis, huruf Plus Jakarta Sans yang tebal untuk judul dan angka, serta
   pilihan aktif berupa pil hitam (putih di mode gelap).
2. Kartu saldo di Beranda menjadi satu-satunya elemen yang menonjol: hitam pekat di mode terang dan
   abu gelap di mode gelap, dengan angka saldo besar tebal dan tombol Tambah hijau.
3. Kaca dipertahankan di lapisan navigasi saja: menu bawah (kapsul kaca gelap), bar judul ringkas
   saat menggulir, menu popup, dialog, dan lembar form.
4. Tampilan terang dan gelap tetap mengikuti pengaturan HP (`ThemeMode.system`), tanpa pilihan tema
   di dalam aplikasi.
5. Semua tes tetap hijau. Tes hanya diubah bila struktur yang dites memang berubah (§10), dengan
   perilaku yang dites tetap sama.

## 3. Bukan sasaran dan anti-sasaran

Bukan sasaran:
- Cincin progres seperti di foto acuan. Isinya baru ada setelah fitur budget (Fase 6). Untuk
  sekarang tidak ada tempat kosong yang disiapkan untuk cincin ini.
- Fitur baru, perubahan skema database, atau perubahan data. Warna dan ikon kategori yang tersimpan
  tetap sama.
- Efek kaca "cair" yang membengkokkan gambar di tepi kaca.
- Mode desktop / layar lebar (ditunda ke setelah v1), ikon aplikasi, dan layar pembuka (splash).
- Pilihan aksen atau tema di dalam aplikasi.

Anti-sasaran (gagal walau secara teknis jalan):
- Teks susah dibaca (kontras di bawah 4,5:1), termasuk teks di kartu saldo dan di atas kaca gelap.
- Aplikasi tersendat saat menggulir di HP Android kelas menengah.
- Ada perilaku yang berubah tanpa disengaja: tombol hilang, aksi pindah tempat yang tidak tercantum
  di §8.1, atau pesan berubah.
- Cakupan tes berkurang.
- Tampilan baru terasa "setengah jadi": sebagian layar masih memakai gradasi atau kaca lama setelah
  Bagian 2 selesai.

## 4. Batasan

- Flutter 3.50 (Dart 3.14), Material diimpor dari `package:material_ui/material_ui.dart`.
- Android dulu. Target sentuh minimal **48 dp**. Tombol bulat 44 dp boleh berada di dalam area
  sentuh 48 dp.
- Isi layar tetap dibatasi `ContentWidth` (±720 dp). Menu bawah dibatasi lebar maksimum 440 dp dan
  diletakkan di tengah.
- Teks UI Bahasa Indonesia. Uang tetap `int` rupiah; format lewat `core/money.dart`.
- Tanpa paket pihak ketiga baru. Blur memakai `BackdropFilter` / `ImageFilter.blur` bawaan
  Flutter.
- Huruf **Plus Jakarta Sans** (Tokotype, Jakarta; lisensi SIL OFL 1.1) **dibundel** sebagai aset
  di repo dan tidak diunduh saat aplikasi jalan. Teks lisensinya didaftarkan lewat
  `LicenseRegistry`. Inter dan lisensinya dihapus dari aset karena tidak dipakai lagi. SF Pro
  tetap tidak boleh dipakai.

## 5. Pendekatan

Cara A dari dokumen lama tetap berlaku: komponen Material yang ada tetap dipakai, tampilannya
diganti lewat tema, ditambah beberapa widget buatan sendiri. Yang perlu diputuskan sekarang adalah
apa yang dilakukan terhadap hasil Bagian 1 yang sudah dibangun.

| Cara | Isi | Untung | Rugi |
|---|---|---|---|
| **1. Revisi fondasi Bagian 1 di tempat (dipilih)** | Token warna, huruf, tema, dan widget bersama Bagian 1 diubah ke v3. Latar gradasi dihapus. Layar lain ikut berubah lewat tema, lalu ditata ulang. | Bagian yang sudah teruji tetap dipakai: menu popup, judul besar yang menciut, pengaturan inset menu bawah, dan aturan kontras tinggi. Perubahan tes terbatas pada yang memang berubah. | Beberapa widget dan tesnya ditulis ulang: latar gradasi, tingkat kaca, tombol bulat, kotak bergrup, dan chip filter. |
| 2. Pertahankan Bagian 1, ganti warna saja | Gradasi dan Inter tetap, hanya warna disesuaikan. | Paling sedikit pekerjaan. | Tidak memenuhi permintaan user: user menolak gradasi dan memilih huruf tebal serta pil hitam. |
| 3. Mulai dari nol | Buang semua widget Bagian 1, bangun set baru. | Bebas dari keputusan lama. | Membuang bagian yang sudah bekerja dan teruji, sehingga risiko regresi lebih besar tanpa hasil yang lebih baik. |

Cara 1 adalah pilihan penulis dokumen. Untuk desain, user memberi arahan berupa hasil yang
diinginkan, bukan cara membangunnya.

Satu pilihan teknis turunan: **menu bawah dibuat sendiri, tidak lagi memakai `NavigationBar`**.
`NavigationBar` selalu menaruh label di bawah ikon, sehingga tidak bisa membentuk pil tab aktif
dengan ikon dan nama berdampingan seperti di mockup. Akibatnya, tes yang mencari `NavigationBar`
diubah (§10).

## 6. Bahasa visual

Nilai di bawah adalah acuan. Mockup menunjukkan hasil akhirnya. Bila keduanya berbeda, bagian ini
yang berlaku.

### 6.1 Warna

| Peran | Terang | Gelap |
|---|---|---|
| Latar dasar (canvas) | `#F2F2F4` | `#000000` |
| Kartu dan kotak daftar | `#FFFFFF` | `#1C1C1E` |
| Garis tepi kartu (1 dp) | `#E8E8EC` | `rgba(255,255,255,0.06)` |
| Teks utama (ink) | `#1C1C1E` | `#F5F5F7` |
| Teks kedua (ink2) | `#66666B` | `#A1A1A6` |
| Hiasan saja: chevron, ikon placeholder (ink3, bukan untuk teks) | `#AEAEB2` | `#636366` |
| Garis pemisah di dalam kartu | `#EDEDF0` | `rgba(255,255,255,0.08)` |
| Sumur ikon: latar ikon dompet, lingkaran chevron | `#F2F2F4` | `#2C2C2E` |
| Tombol bulat (Akun, +, ✕) | `#E5E5EA` | `#2C2C2E` |
| Garis tepi chip filter dan chip bulan | `#E2E2E7` | `rgba(255,255,255,0.08)` |
| **Pilihan aktif dan tombol utama** | `#1C1C1E` | `#F5F5F7` |
| Teks di atas pilihan aktif | `#FFFFFF` | `#000000` |
| Teks kecil di atas pilihan aktif (tahun di chip bulan) | `rgba(255,255,255,0.66)` | `rgba(0,0,0,0.60)` |
| Jalur segmented | `#E5E5EA` | `#2C2C2E` |
| **Kartu saldo** | `#000000` | `#2C2C2E` |
| Teks utama di kartu saldo | `#FFFFFF` | `#FFFFFF` |
| Teks kedua di kartu saldo | `rgba(255,255,255,0.64)` | `rgba(255,255,255,0.64)` |
| Tombol kedua di kartu saldo (Scan) | `rgba(255,255,255,0.14)` | `rgba(255,255,255,0.12)` |
| **Hijau tombol Tambah** | `#5AD67D` | `#5AD67D` |
| Teks di atas hijau | `#062A12` | `#062A12` |
| Pemasukan (teks nominal) | `#17803D` | `#5AD67D` |
| Pengeluaran (teks nominal) | `#C4001A` | `#FF6961` |
| Hapus / error | `#C4001A` | `#FF6961` |
| Menu bawah (kaca gelap) | `rgba(22,22,24,0.80)` | `rgba(44,44,46,0.80)` |
| Garis tepi menu bawah (0,5 dp) | `rgba(255,255,255,0.12)` | `rgba(255,255,255,0.12)` |
| Ikon tab tidak aktif | `rgba(255,255,255,0.80)` | `rgba(255,255,255,0.76)` |
| Pil tab aktif | `#FFFFFF` | `#F5F5F7` |
| Ikon dan teks di pil tab aktif | `#1C1C1E` | `#000000` |
| Menu popup dan dialog (kaca kuat) | `rgba(250,250,252,0.80)` | `rgba(40,40,42,0.82)` |
| Garis tepi menu popup (0,5 dp) | `rgba(255,255,255,0.85)` | `rgba(255,255,255,0.12)` |
| Pemisah di menu popup | `rgba(60,60,67,0.14)` | `rgba(255,255,255,0.10)` |
| Lembar form | `rgba(244,244,246,0.94)` | `rgba(28,28,30,0.94)` |
| Sel di dalam lembar form | `#FFFFFF` | `#2C2C2E` |
| Bar judul ringkas | `rgba(242,242,244,0.80)` | `rgba(0,0,0,0.72)` |
| Layar redup di balik menu popup | `rgba(0,0,0,0.14)` | `rgba(0,0,0,0.40)` |
| Latar di balik lembar form | `rgba(0,0,0,0.30)` di atas canvas | `rgba(0,0,0,0.60)` di atas canvas |

Hijau tombol Tambah hanya dipakai di kartu saldo. Di tempat lain, tombol utama memakai warna pilihan
aktif (hitam di terang, putih di gelap).

**Nominal di daftar transaksi** (baris Riwayat): pengeluaran memakai warna pengeluaran (merah)
dengan tanda "−" (U+2212), pemasukan memakai warna pemasukan dengan "+", pindah dana memakai ink2
tanpa tanda. Angka ringkasan dan saldo tetap ink, yaitu total saldo, angka kartu "Pengeluaran
bulan ini", saldo dompet, dan angka besar di form. Selain untuk nominal pengeluaran, merah hanya
dipakai untuk aksi hapus dan error.

Warna pengeluaran untuk sekarang sama dengan warna hapus/error, tapi dibuat sebagai token sendiri
di `AppColors` supaya bisa diatur terpisah nanti.

**Ikon kategori:** latar bulat dari warna kategori yang tersimpan dengan transparansi (±14% di
terang, ±22% di gelap) dan glyph berwarna kategori, sama seperti Bagian 1. Kategori yang warnanya
tidak terbaca di mode gelap (mis. hampir putih) memakai ink2 untuk glyph.

### 6.2 Latar

Polos: warna canvas saja, tanpa gradasi, di semua layar. Widget latar gradasi (`AmbientBackground`)
dihapus.

### 6.3 Kaca

| Tingkat | Dipakai untuk | Isi | Blur |
|---|---|---|---|
| **Kaca gelap** | menu bawah | baris "Menu bawah" di §6.1, kilau tipis putih 10% di tepi atas | 24, saturasi 1,8 |
| **Kaca latar** | bar judul ringkas saat menggulir | baris "Bar judul ringkas" | 24, saturasi 1,8 |
| **Kaca kuat** | menu popup, dialog, lembar form | baris "Menu popup" / "Lembar form" | 40, saturasi 1,9 |

Semua yang lain padat (tanpa transparansi): kartu, kotak daftar, kartu saldo, tombol bulat, chip,
dan segmented.

Bayangan lembut hanya untuk benda yang mengambang:
- menu bawah: `0 14 34` hitam 24% di terang, 60% di gelap;
- menu popup: `0 24 60` hitam 20% di terang, 60% di gelap;
- lembar form: `0 −10 40` hitam 18%.

Kartu dan daftar tidak berbayangan.

**Aturan kinerja:** `BackdropFilter` hanya dipakai bila ada isi yang bergerak di belakangnya, yaitu
menu bawah, bar judul ringkas, menu popup, dan dialog. Lembar form berdiri di atas latar rata
(§7 butir 9), jadi cukup isi transparan tanpa blur.

### 6.4 Huruf

Plus Jakarta Sans, ketebalan 400/500/600/700/800. Semua angka uang memakai angka tabular
(`FontFeature.tabularFigures()`; fitur `tnum` ada di huruf ini).

| Gaya | Ukuran / tinggi baris | Tebal | Tracking | Pemakaian |
|---|---|---|---|---|
| Judul besar | 32 / 38 | 800 | −0,9 | judul layar |
| Angka utama | 44 / 50 (+ "Rp" 22 / 28, tebal 700, warna kedua) | 800 | −1,6 | total saldo, angka besar di form |
| Angka kartu | 26 / 32 | 800 | −0,8 | pengeluaran bulan ini |
| Judul bagian | 20 / 26 | 800 | −0,5 | "Dompet" di Beranda |
| Judul kelompok | 15 / 20 | 800 | −0,2 | "Hari ini", "Rincian" |
| Judul lembar / bar ringkas | 17 / 22 | 800 | −0,3 | judul di kepala form, judul kecil saat menggulir |
| Judul baris | 16 / 21 | 700 | −0,2 | nama dompet, toko, menu popup (600) |
| Nominal baris | 16 / 21 | 700 | −0,2 | saldo dan nominal di daftar |
| Label form | 16 / 21 | 600 | −0,2 | "Tanggal", "Dompet" |
| Nilai form | 16 / 21 | 500 | −0,2 | nilai di kanan baris form (ink2) |
| Tombol | 16 / 21 | 700 | −0,2 | Tambah, Scan, Tambah baris |
| Tombol kecil | 15 / 20 | 700 | −0,1 | Simpan, label tab aktif, Kelola |
| Chip | 15 / 20 | 600 | −0,1 | chip filter |
| Segmented | 14 / 18 | 700 | −0,1 | Pengeluaran / Pemasukan / Pindah dana |
| Label kecil | 14 / 18 | 600 | 0 | tanggal di atas judul Beranda, "Total", label kartu pengeluaran |
| Label kartu saldo | 15 / 20 | 600 | 0 | "Total saldo" |
| Keterangan | 13 / 17 | 500 | 0 | sub-baris, catatan kaki (ink2) |
| Chip bulan | tahun 11 / 14 (600), bulan 16 / 20 (800) | | | pemilih bulan Riwayat |

### 6.5 Bentuk dan ukuran

| Bagian | Ukuran |
|---|---|
| Kartu saldo | radius 28, padding 22 / 20 |
| Kartu dan kotak daftar | radius 24, garis tepi 1 dp |
| Sel di dalam lembar form | radius 22 |
| Lembar form | radius 36, jarak 8 dp dari tepi layar, mulai ±54 dp dari atas (di bawah status bar) |
| Menu popup | radius 24, lebar 262 (mengikuti isi, tetap dalam batas layar seperti sekarang) |
| Tombol utama di kartu saldo | kapsul tinggi 52 |
| Tombol Simpan | kapsul tinggi 44 |
| Chip filter | kapsul tinggi 44 |
| Chip bulan | 52 × 64, kapsul |
| Segmented | jalur 48, pil 40, radius penuh |
| Tombol bulat | lingkaran 44 di dalam area sentuh 48 |
| Menu bawah | kapsul tinggi 64, padding 6, jarak antar-tab 4. Pil aktif tinggi 52 (padding 14 kiri, 18 kanan, ikon 22 + jarak 8 + label). Tab tidak aktif lingkaran 52 dengan ikon 24. Lebar mengikuti isi (tidak direntang), di tengah, 16 dp di atas inset bawah sistem. |
| Baris daftar | tinggi 68. Ikon 40: kotak radius 12 untuk dompet, bulat untuk kategori/transaksi. Garis pemisah menjorok sejajar teks. |

### 6.6 Ikon

Ikon Material yang sudah ikut di aplikasi, varian outlined/rounded bergaris tipis, tanpa paket ikon
baru. Ikon dompet di daftar berwarna ink di atas sumur ikon. Peta ikon kategori (`kCategoryIcons`)
tetap memakai kunci yang sama.

## 7. Komponen bersama

Nama kelas boleh diganti builder selama perannya sama. Yang tercantum di bawah adalah perubahan
dari kode Bagian 1.

1. **Token dan tema** (`core/theme/`): `AppColors` memakai tabel §6.1. Token lama yang tidak
   terpakai dihapus: gradasi, kaca terang, frost, dan pil tab abu. `AppTypography` memakai tabel
   §6.4. `buildAppTheme` mengatur:
   - `scaffoldBackgroundColor` = canvas;
   - `FilledButton` = pilihan aktif;
   - `SegmentedButton` = jalur + pil pilihan aktif, tanpa ikon centang;
   - `TextField` terisi = warna sel, radius 16, tanpa garis;
   - `PopupMenu` dan `AlertDialog` = kaca kuat;
   - `SnackBar` = kapsul mengambang di atas menu bawah, dengan warna pilihan aktif;
   - `ListTile`, `ExpansionTile`, `ProgressIndicator`, `IconButton`, dan `TextButton` dari token.

   Status bar mengikuti tema.
2. **Huruf:** file Inter diganti Plus Jakarta Sans statis per ketebalan (400–800) dari rilis resmi
   Tokotype, beserta `OFL.txt`. `pubspec.yaml` dan pendaftaran lisensi diperbarui.
3. **Latar:** `AmbientBackground` dan tesnya dihapus. Layar memakai canvas polos dari tema.
4. **Permukaan kaca** (`GlassSurface`): tingkatnya menjadi kaca gelap, kaca latar, dan kaca kuat
   (§6.3). Aturan kontras tinggi tetap: semua kaca menjadi permukaan padat dengan garis tepi tegas.
5. **Permukaan padat** (baru, atau `GroupedSection` yang diubah): kartu putih/`#1C1C1E` radius 24
   dengan garis tepi 1 dp, berisi baris dengan pemisah menjorok. Dipakai untuk kotak daftar, kartu
   pengeluaran, dan baris "Diarsipkan".
6. **Tombol bulat** (`GlassIconButton` → padat): lingkaran isi "tombol bulat", ikon ink, tooltip
   wajib. Tooltip = label aksesibilitas dan cara tes menemukannya.
7. **Chip filter** (`GlassChoiceChip`): tanpa pilihan = kapsul putih bergaris tepi dengan nama
   filter dan chevron ke bawah. Ada pilihan = kapsul pilihan aktif (hitam/putih) dengan nama yang
   dipilih. Perilaku menu filter tetap, termasuk "Hapus filter".
8. **Menu popup** (`GlassMenu`): tetap, dengan warna kaca kuat v3. Kepala menu (nama dan saldo)
   tetap ada. "Hapus" berwarna merah.
9. **Halaman bergaya lembar** (form transaksi, dompet, kategori): tetap halaman (route) seperti
   sekarang, muncul dengan geser dari bawah. Di belakang lembar ada canvas yang diredupkan (baris
   "Latar di balik lembar form"), bukan layar sebelumnya. Lembarnya memakai isi kaca kuat tanpa
   blur.

   Kepala lembar:
   - tombol bulat ✕ di kiri (tooltip "Batal", kembali seperti tombol kembali sekarang);
   - judul di tengah (gaya "Judul lembar");
   - tombol kapsul **"Simpan"** di kanan, tetap `FilledButton` bertuliskan "Simpan".

   Hanya form transaksi mode ubah yang mendapat ikon hapus merah (tooltip "Hapus") sebelum
   "Simpan". Isi form ada di sel-sel padat (warna sel) radius 22. Baris pemilih: label di kiri,
   nilai ink2 dan chevron ink3 di kanan.

   **"Simpan" di kepala lembar** mengikuti aturan tombol Simpan sekarang: nonaktif selama form
   belum valid atau sedang menyimpan, dan aktif begitu form valid. Karena tombolnya pindah ke atas,
   pesan form ikut naik supaya tetap dekat dengan tombol:
   - petunjuk "kenapa belum bisa disimpan" dan pesan gagal menyimpan tampil di satu tempat tepat di
     bawah angka besar (form transaksi), atau tepat di bawah kepala lembar sebelum sel pertama (form
     dompet dan kategori);
   - catatan saldo awal di form transaksi ("Waktu ini sebelum saldo awal …") tampil tepat di bawah
     sel Tanggal/Dompet, karena isinya tentang tanggal dan dompet itu.

   Isi pesan dan kunci tesnya (mis. `tx-form-error`) tetap. Halaman yang bukan lembar, yaitu
   onboarding ("Simpan & lanjut", "Lanjut") dan daftar template ("Tambah"), tetap memakai tombol di
   bawah seperti sekarang.

   **Baris pemilih** (Dompet, Dari/Ke dompet, kategori di tiap baris rincian, kategori induk)
   membuka **menu kaca** yang menempel pada baris itu, sama seperti chip filter. Isinya sama dengan
   pilihan sekarang: saldo di kanan bila ada, sub-kategori menjorok, dan tanda pada pilihan yang
   sedang terpilih. Tanpa pilihan, baris tampil nonaktif. `ChoiceField` diganti tampilannya dengan
   peran yang sama, bukan lagi dropdown Material.
10. **Kepala judul besar** (`LargeTitleScaffold`): judul besar di kiri dan tombol bulat di kanan,
    dengan label kecil opsional di atas judul (untuk tanggal di Beranda). Saat digulir, bar ringkas
    berkaca latar muncul di atas dengan judul gaya "Judul lembar" di tengah dan tombol yang sama.
    Perilaku menciut, kunci tes, dan status bar dari Bagian 1 tetap.
11. **Menu bawah** (dibuat sendiri, menggantikan `NavigationBar` di dalam kapsul):
    - Bentuk: kapsul kaca gelap seperti di §6.5. Tab aktif berupa pil dengan ikon terisi (rounded)
      dan nama tab berdampingan. Tab lain cukup ikon outlined tanpa nama terlihat.
    - Aksesibilitas: setiap tab punya label nama tab (lewat tooltip untuk tab ikon saja) dan status
      terpilih.
    - Perilaku: sama dengan sekarang. Mengetuk tab berpindah cabang, dan mengetuk tab yang sedang
      aktif kembali ke awal cabang.
    - Animasi: perpindahan pil boleh beranimasi pendek dan tenang. Dengan "kurangi animasi", pil
      langsung pindah.
    - Ukuran teks: label tab aktif berhenti membesar di 130%. Kapsul harus muat di layar 360 dp
      pada teks 130% untuk tab mana pun, termasuk "Kategori". Bila tidak muat, label pil mengecil
      agar muat dan tidak boleh meluber.
    - Kunci `glass-tab-bar`, jarak bawah isi layar, dan pengaturan inset dari Bagian 1 tetap.
12. **Chip bulan** (baru, untuk Riwayat): lihat §8.3.

## 8. Per layar

**Teks tetap.** Judul layar, label, dan pesan yang ada sekarang tidak diganti. Teks di mockup yang
berbeda dari aplikasi hanya contoh, jadi tidak diikuti, misalnya:
- "Transaksi baru" (judul tetap "Tambah transaksi");
- "Scan struk" (tetap "Scan");
- "Pengeluaran Desember 2026".

Teks baru hanya yang disebut di §8.2 ("Dari N dompet aktif") dan §8.5 ("Total Rp… di N dompet"
dan catatan kaki saldo).

### 8.1 Perubahan letak yang sudah dilihat user di mockup

1. Di form transaksi, **Total** tampil di atas dengan angka besar (gaya Angka utama), tepat di bawah
   pilihan jenis. Total di bawah form dihapus.
2. Di Riwayat, Dompet, dan Kategori, tombol tambah adalah **tombol "+" bulat** di samping judul.
   Tombol melayang (FAB) dihapus, termasuk FAB "Tambah" di Beranda (Tambah pindah ke kartu saldo).
3. Di Riwayat, **nama dompet ada di kanan, di bawah nominal**. Di bawah nama toko cukup nama
   kategori (atau "Beberapa kategori"). Pindah dana tetap berjudul "BCA → GoPay" dengan sub
   "Pindah dana" dan tanpa nama dompet di kanan.
4. Menu dompet dan menu kategori tampil sebagai **menu kaca** di dekat tombol ⋯, dengan nama dan
   saldo dompet di kepala menu.
5. **Baru di v3:** pemilih bulan Riwayat berubah dari panah ‹ › menjadi **deretan chip bulan**
   (§8.3).
6. **Baru di v3:** menu bawah menampilkan nama hanya pada tab aktif (§7 butir 11).

### 8.2 Beranda

Dari atas ke bawah:

1. **Kepala:** tanggal kecil ("Minggu, 20 Desember", hari ini dalam id_ID), lalu judul besar
   "Beranda". Di kanannya tombol bulat **Akun** (tooltip "Akun") yang membuka menu kaca berisi
   "Keluar".
2. **Kartu saldo** (warna kartu saldo): "Total saldo", angka utama dengan "Rp" kecil, dan teks baru
   "Dari N dompet aktif". Di bawahnya ada dua kapsul berdampingan:
   - **Tambah**: hijau, ikon +, membuka form tambah transaksi seperti FAB sekarang.
   - Tombol **Scan** (tombol kedua di kartu saldo): teks, ikon kunci, dan ajakan "Buat dompet dulu"
     / "Buat kategori dulu" tetap seperti `ScanGate` sekarang.

   Bila label tombol Scan tidak muat di setengah lebar kartu (mis. "Buat kategori dulu" di layar
   360 dp, atau teks besar), kedua tombol ditumpuk: Tambah di atas, Scan di bawah, masing-masing
   selebar kartu.
3. **Kartu pengeluaran** (padat): label "Pengeluaran bulan ini", nama bulan (`formatMonth`, seperti
   sekarang) sebagai keterangan, angka kartu, dan chevron dalam lingkaran sumur ikon. Diketuk
   membuka tab Riwayat pada bulan berjalan.
4. **Dompet:** judul bagian "Dompet" dengan tautan "Kelola" (ink2, ke tab Dompet). Di bawahnya
   kotak daftar dompet aktif, tiap baris berisi:
   - ikon jenis dompet;
   - nama dompet;
   - bintang terisi + "Dompet utama" untuk dompet utama, atau nama jenisnya untuk dompet lain;
   - saldo.
5. **Paling bawah:** "Masuk sebagai <email>" sebagai keterangan kecil.

Angka saldo dan nominal yang sangat besar mengecil agar muat, tidak terpotong. Kunci tes yang ada
(`total-balance`, `month-expense`, dan lainnya) tetap dipasang pada elemen yang setara.

### 8.3 Riwayat

**Kepala:** judul besar "Riwayat" dan tombol "+" (tooltip "Tambah transaksi").

**Chip bulan** (menggantikan pemilih bulan ‹ ›):
- Deretan chip yang bisa digeser ke samping. Tiap chip berisi tahun kecil di atas dan nama bulan
  pendek di bawah: Jan, Feb, Mar, Apr, Mei, Jun, Jul, Agu, Sep, Okt, Nov, Des.
- Chip bulan terpilih memakai warna pilihan aktif. Chip lain putih/`#1C1C1E` bergaris tepi.
- Rentang: Januari 2000 sampai 12 bulan setelah bulan berjalan. Rentang ini sama dengan rentang
  tanggal di form transaksi, yang mengizinkan tanggal sampai satu tahun ke depan, jadi transaksi
  bertanggal depan tetap bisa dibuka.
- Saat layar dibuka, atau saat bulan diganti dari tempat lain (mis. kartu pengeluaran Beranda),
  chip terpilih digeser sampai terlihat, dengan bulan berjalan di tepi kanan bila itu yang
  terpilih.
- Mengetuk chip memilih bulan itu, dengan perilaku yang sama seperti tombol ‹ › sekarang:
  kembali ke atas, menjaga filter, dan memuat bulan itu.
- Aksesibilitas: label tiap chip adalah nama bulan lengkap dan tahun (`formatMonth`, mis.
  "Desember 2026"), dengan status terpilih.

**Chip filter:** "Semua dompet" dan "Semua kategori" (§7 butir 7).

**Daftar per tanggal:** judul kelompok ("Hari ini", "Kemarin", "Jumat, 18 Desember"), lalu kotak
daftar berisi baris transaksi (§8.1 butir 3). Daftar menggulir di belakang menu bawah. Pesan kosong
dan pesan error tetap sama.

### 8.4 Kategori

- **Kepala:** judul besar dengan dua tombol bulat, yaitu tambah dari template (tooltip "Tambah
  dari template") dan "+" (tooltip "Kategori baru").
- **Jenis:** pilihan Pengeluaran/Pemasukan memakai segmented dengan pil pilihan aktif.
- **Daftar:** pohon kategori dalam kotak daftar. Induk tampil sebagai baris biasa, sub menjorok di
  bawahnya.
- **Menu per kategori:** menu kaca (§8.1 butir 4).
- **Diarsipkan:** "Diarsipkan (n)" sebagai baris padat yang bisa dibuka.

### 8.5 Dompet

Dari atas ke bawah:
- judul besar dan tombol "+" (tooltip "Dompet baru");
- teks baru "Total Rp… di N dompet" (dompet aktif);
- kotak daftar dompet dengan tombol ⋯ (kunci `wallet-menu-<id>` tetap);
- baris padat "Diarsipkan (n)";
- catatan kaki baru: "Saldo dihitung dari saldo awal, lalu ditambah semua transaksi sejak tanggal
  saldo awal."

### 8.6 Tambah / ubah transaksi

Halaman bergaya lembar (§7 butir 9).

**Judul** tetap seperti sekarang: "Tambah transaksi", atau "Ubah pengeluaran / pemasukan / pindah
dana" di mode ubah. Jenis tidak bisa diganti saat mengubah, jadi judul inilah yang menunjukkan
jenisnya.

**Urutan isi:**
1. segmented jenis (Pengeluaran / Pemasukan / Pindah dana, hanya saat menambah);
2. angka besar;
3. sel pemilih: Tanggal, Dompet atau Dari/Ke dompet;
4. isian toko/penerima atau "Dari siapa";
5. kelompok "Rincian";
6. catatan.

Semua aturan validasi dan pesan error tetap.

**Baris rincian tetap diisi langsung di tempat.** Tidak ada lembar editor terpisah dan tidak ada
ketukan tambahan. Setiap baris adalah satu blok ringkas di dalam sel:
- atas: deskripsi di kiri dan jumlah di kanan, masing-masing dalam kotak isian sendiri (warna
  canvas, garis tepi 1 dp, radius 14) dengan label kecil yang selalu terlihat ("Deskripsi" dengan
  placeholder "Opsional", dan "Jumlah" dengan "Rp" tepat di depan angka, angka tabular). Pada teks
  besar kedua kotak bersusun ke bawah (diubah 2026-12-23 atas permintaan user: dua isian tanpa
  bingkai dalam satu sel membingungkan);
- bawah: pemilih kategori sebagai baris kecil berwarna ink2 dengan ikon kategori;
- tombol hapus baris (tooltip "Hapus baris") muncul dengan aturan yang sama seperti sekarang.

Kunci tes `line-category-N`, `line-amount-N`, `line-description-N`, dan `line-remove-N` tetap. Di
bawah baris ada "Tambah baris" dan catatan kaki "Total dihitung dari jumlah semua baris."

**Angka besar** di atas menunjukkan nilai yang akan dicatat:
- pengeluaran/pemasukan: jumlah semua baris, dengan label "Total";
- pindah dana: isi "Jumlah", dengan label "Jumlah". Isian "Jumlah" tetap berada di sel bersama
  Dari/Ke dompet.

Angka besar hanya tampilan, bukan isian.

### 8.7 Form dompet dan kategori, template, onboarding

Memakai pola yang sama:
- halaman bergaya lembar untuk form;
- kepala judul besar untuk daftar template;
- kotak daftar dan segmented untuk pilihan.

Onboarding ("Buat dompet pertama", "Pilih kategori") memakai judul besar di atas canvas polos. Tombol
keluar tetap tersedia sebagai tombol bulat (tooltip "Keluar").

### 8.8 Masuk dan memuat

- **Masuk:** canvas polos, "DanaSense" besar (Plus Jakarta Sans 800, ±40), satu kalimat penjelasan
  yang sudah ada, dan kapsul pilihan aktif "Masuk dengan Google" dengan ikon.
- **Memuat:** canvas polos, indikator memuat bergaya tipis, dan "Memuat data…". Layar gagal memuat
  tetap punya "Coba lagi" dan "Keluar".

## 9. Aksesibilitas dan kinerja

**Kontras:**
- Teks ≥ 4,5:1 di terang dan gelap. Nilai §6.1 sudah dicek:
  - ink2 di atas kartu putih ±5,7:1, di atas canvas ±5,1:1;
  - ink2 gelap di atas `#1C1C1E` ±6,6:1;
  - pemasukan terang di atas putih ±5,0:1;
  - pengeluaran terang (`#C4001A`) di atas putih ±6,2:1, pengeluaran gelap (`#FF6961`) di atas
    `#1C1C1E` ±6,0:1;
  - teks kedua kartu saldo di atas hitam ±8:1.
- Ink3 dan ikon tab tidak aktif tidak dipakai untuk teks.
- **Kontras tinggi** (`MediaQuery.highContrastOf`): semua kaca menjadi padat, dan garis tepi kartu
  serta pemisah lebih tegas. Menurut dokumentasi Flutter, tanda ini hanya terbaca di Android 14
  (API 34) ke atas. Di HP yang lebih lama, perilakunya hanya dibuktikan lewat tes widget.

**Gerak:** dengan **kurangi animasi** (`MediaQuery.disableAnimationsOf`), transisi geser dan
perpindahan pil tab diganti muncul langsung.

**Ukuran teks dan nominal:**
- **Teks besar** sampai 200%: judul besar boleh turun ke dua baris.
- Angka utama dan nominal mengecil agar muat (seperti `TrailingAmount` sekarang), tidak terpotong
  dan tidak meluber.
- Chip bulan dan chip filter tumbuh tinggi mengikuti teks.
- Nominal sangat besar (mis. Rp999.999.999.999) tetap muat di kartu saldo dan baris daftar.

**Sentuh dan tata letak:**
- Semua tombol ikon punya tooltip. Target sentuh ≥ 48 dp.
- Edge-to-edge: isi dan menu bawah menghormati inset sistem.

**Kinerja:**
- Ikuti aturan blur §6.3. Menghapus latar gradasi juga menghilangkan `ShaderMask` (saveLayer) dari
  Bagian 1.
- Saat menggulir Riwayat yang panjang tidak boleh ada patah-patah yang terlihat di HP kelas
  menengah. User mengeceknya manual di HP-nya.

## 10. Tes dan pengiriman

**Tes baru:**
- menu bawah: nama tampil hanya di tab aktif, semua tab punya label aksesibilitas dan status
  terpilih, mengetuk tab berpindah, mengetuk tab aktif kembali ke awal cabang, dan muat di 360 dp
  pada teks 130%;
- chip bulan: bulan terpilih ditandai, rentang berakhir 12 bulan setelah bulan berjalan, mengetuk
  chip mengganti bulan, dan chip terpilih terlihat saat layar dibuka;
- kartu saldo memakai warna kartu saldo dan tombol Tambah hijau;
- di baris Riwayat, nominal pengeluaran memakai warna pengeluaran, pemasukan warna pemasukan, dan
  pindah dana ink2, di terang dan gelap;
- tombol Scan dan Tambah ditumpuk saat label Scan tidak muat;
- chip filter berubah ke warna pilihan aktif saat ada filter;
- segmented terpilih memakai warna pilihan aktif di terang dan gelap;
- huruf tema adalah Plus Jakarta Sans dan angka uang tabular;
- kontras tinggi membuat semua kaca padat.

**Tes yang ada tetap hijau.** Perubahan yang diperkirakan:
- `AmbientBackground` dihapus, jadi tesnya ikut dihapus.
- Tes token, tema, dan huruf diperbarui ke nilai v3.
- `NavigationBar` tidak dipakai lagi. Tes yang mencarinya beralih ke pencari tab di menu bawah
  baru, berdasarkan label aksesibilitas di dalam `glass-tab-bar`:
  - `router_test`, `shell_test`;
  - `riwayat_screen_test`, `dompet_screen_test`;
  - `kategori_screen_test`, `template_screen_test`;
  - `onboarding_test`.
- Tes Riwayat yang mengetuk "Bulan sebelumnya" / "Bulan berikutnya" beralih ke mengetuk chip
  bulan berdasarkan labelnya.
- FAB dihapus. Tes yang mengetuk `FloatingActionButton` "Tambah" beralih ke tombol yang setara:
  Tambah di kartu saldo, atau "+" bertooltip "Tambah transaksi".
- Tombol "Keluar" di Beranda pindah ke menu Akun, jadi tes yang mengetuknya membuka menu dulu.
- Tes tombol bulat, kotak daftar, dan chip filter diperbarui untuk permukaan padat.

`flutter analyze` harus bersih dan `flutter test` hijau sebelum tugas mana pun ditandai selesai.

**Pemeriksaan manual** oleh user di HP Android-nya: terang, gelap, teks besar, kontras tinggi (bila
Android 14+), dan menggulir Riwayat.

**Dikirim dalam dua bagian**, supaya user bisa memeriksa fondasi baru di HP sebelum semua layar
diubah:
1. **Bagian 1 (revisi):**
   - warna, huruf, dan tema v3;
   - komponen bersama (§7), termasuk halaman bergaya lembar dan baris pemilih dengan menu kaca;
   - menu bawah baru dan kepala judul besar;
   - layar **Riwayat** (chip bulan) dan **Beranda** (kartu saldo);
   - **form tambah/ubah transaksi** (§8.6), karena tombol Tambah di kartu saldo dan "+" di Riwayat
     membukanya, dan user pasti mencobanya saat memeriksa di HP.

   Berhenti di sini, lalu user memeriksa di HP-nya. Pemeriksaan ini menggantikan pemeriksaan HP
   Bagian 1 lama yang belum dilakukan. Layar lain sudah ikut tema baru tapi belum ditata ulang.
   Form dompet dan kategori sudah memakai pemilih baru, tapi kepala lembarnya baru dibuat di
   Bagian 2.
2. **Bagian 2** (setelah user oke): Dompet, Kategori, form dompet dan kategori, template,
   onboarding, masuk, dan memuat.

Keduanya di-commit ke `development` seperti biasa. Di akhir Bagian 2, `CLAUDE.md` diperbarui:
baris keputusan "Tampilan", baris Struktur untuk folder huruf, dan daftar komponen kaca.

## 11. Diserahkan ke builder

- Nama dan pembagian file token, widget padat, dan widget kaca di `app/lib/core/`.
- Cara membangun menu bawah buatan sendiri (`Row` dengan `Semantics`, `AnimatedContainer`, dan
  lainnya) selama perilaku dan aksesibilitas §7 butir 11 terpenuhi.
- Cara membangun deretan chip bulan (mis. `ListView.builder` horizontal) dan cara menggulir ke chip
  terpilih.
- Durasi dan kurva animasi (pendek, tenang, tidak memantul).
- Pemetaan ikon Material ke varian outlined/rounded per tempat.
- Tampilan fokus isian teks di dalam sel form, selama fokus terlihat jelas.
- Hal kecil yang tidak diatur dokumen ini, selama kontras §9 terpenuhi dan teks tetap:
  - warna menu bawah saat kontras tinggi;
  - letak tanda minus pada total saldo negatif;
  - tombol kembali di halaman template;
  - warna ikon pindah dana dan "Beberapa kategori";
  - gaya teks isi yang tidak ada di tabel §6.4.

## 12. Keputusan

Dari user (20 Desember 2026):
- Latar gradasi diganti. Arah desain mengikuti foto acuan dengan sebagian Liquid Glass tetap
  ("Sudah pas, buatkan mockup v3").
- Mockup v3 disetujui ("Mockup v3 sudah pas"). Isinya:
  - latar polos;
  - kartu putih padat;
  - kartu saldo hitam dengan tombol Tambah hijau;
  - Plus Jakarta Sans;
  - pil hitam untuk pilihan aktif;
  - deretan chip bulan;
  - menu bawah kaca gelap dengan pil putih;
  - kaca di menu bawah, menu popup, dan lembar form.
- Nominal pengeluaran di daftar berwarna merah ("Merah lebih baik", 21 Desember 2026), bukan ink
  seperti di mockup.
- Tetap dari sebelumnya:
  - terang/gelap ikut HP;
  - aksen Netral;
  - cara A (tata ulang tampilan);
  - perubahan letak §8.1 butir 1–4.

Pilihan penulis dokumen (bisa dikoreksi user saat membaca):
- Cara 1, revisi fondasi Bagian 1 di tempat (§5), dengan menu bawah buatan sendiri.
- Rentang chip bulan Januari 2000 sampai 12 bulan ke depan (§8.3).
- Bar judul ringkas berkaca latar dengan warna §6.1. Bar ini tidak ada di mockup.
- Di belakang lembar form ada canvas yang diredupkan, bukan layar sebelumnya. Lembarnya tanpa blur
  (§7 butir 9).
- Tombol Tambah dan Scan ditumpuk bila label Scan tidak muat (§8.2).
- Angka besar di form memakai gaya yang sama dengan kartu saldo (44). Mockup memakai 46.
- Bagian 1 revisi mencakup Beranda, supaya kartu saldo ikut diperiksa di HP (§10).
- Bagian 1 revisi juga mencakup form transaksi bergaya lembar (§10).
- Merah pengeluaran sama dengan merah hapus/error, dengan token sendiri. Yang merah hanya nominal
  per transaksi di daftar. Angka ringkasan dan saldo tetap ink (§6.1).
- "Simpan" di kepala lembar tetap nonaktif selama form belum valid. Petunjuk dan pesan gagal pindah
  ke bawah angka besar, dan catatan saldo awal pindah ke bawah sel Tanggal/Dompet (§7 butir 9).
- Baris pemilih membuka menu kaca, bukan dropdown Material dan bukan halaman daftar terpisah (§7
  butir 9).
