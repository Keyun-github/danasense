# Desain tampilan: gaya kaca ala Apple

Tanggal: 2026-12-20 · Status: draf, menunggu persetujuan user · Ukuran: proyek (semua layar)

Dasar: percakapan 20 Desember 2026, mockup di canvas "Mockup DanaSense bergaya Apple"
(https://claude.ai/artifact/JpfPPHpEEdnYiD9WBkrv2D, 4 layar × terang/gelap), `CLAUDE.md`, dan kode
aplikasi di `development` per commit `f6a9130` (Fase 3 Bagian 1–3 selesai).

## 1. Tujuan dan alasan

User ingin DanaSense terlihat **rapi, elegan, dan mahal**, memakai bahasa desain Apple, khususnya
gaya kaca yang baru (Liquid Glass). Tampilan sekarang masih Material 3 bawaan: aksen teal, Roboto,
kartu, dan tombol melayang (FAB). User tidak suka aksen teal.

Ini murni pekerjaan tampilan. Fungsi, data, dan alur aplikasi tidak berubah, kecuali beberapa
perubahan letak yang sudah dilihat user di mockup (§8.1).

## 2. Sasaran

1. Semua layar memakai bahasa visual yang sama (§6): huruf Inter, judul besar, angka saldo besar dan
   tipis, daftar dalam kotak membulat, latar gradasi lembut, dan lapisan kaca.
2. Tampilan **terang dan gelap mengikuti pengaturan HP** (`ThemeMode.system`). Tidak ada pilihan
   tema di dalam aplikasi.
3. **Aksen Netral**: hitam di mode terang, putih di mode gelap. Teal tidak dipakai lagi sebagai
   aksen.
4. **Kaca hanya di lapisan navigasi**, seperti Apple: menu bawah, tombol bulat di atas, bar judul
   ringkas saat menggulir, lembar form, menu, dan dialog. Daftar dan angka tetap padat supaya mudah
   dibaca.
5. Semua tes yang ada tetap hijau. Tes hanya diubah bila struktur yang dites memang berubah
   (§10), dengan perilaku yang dites tetap sama.

## 3. Bukan sasaran dan anti-sasaran

Bukan sasaran:
- Efek kaca "cair" yang membengkokkan gambar di tepi kaca (cara C). Bisa ditambahkan nanti, khusus
  menu bawah.
- Fitur baru, perubahan skema database, atau perubahan data. Palet warna dan ikon kategori yang
  tersimpan tetap sama, termasuk warna bawaan kategori baru (`#0B7A75`).
- Mode desktop / layar lebar (sudah ditunda ke setelah v1).
- Ikon aplikasi dan layar pembuka (splash).
- Pilihan aksen atau tema di dalam aplikasi. Tweaks Biru/Indigo hanya ada di mockup.

Anti-sasaran (gagal walau secara teknis jalan):
- Teks di atas kaca susah dibaca (kontras di bawah 4,5:1).
- Aplikasi tersendat saat menggulir di HP Android kelas menengah.
- Ada perilaku yang berubah tanpa disengaja: tombol hilang, aksi pindah tempat yang tidak tercantum
  di §8, atau pesan berubah.
- Cakupan tes berkurang.

## 4. Batasan

- Flutter 3.50 (Dart 3.14), Material diimpor dari `package:material_ui/material_ui.dart`.
- Android dulu. Target sentuh minimal **48 dp** (pedoman Android). Lingkaran kaca 44 dp boleh
  berada di dalam area sentuh 48 dp.
- Isi layar tetap dibatasi `ContentWidth` (±720 dp). Menu bawah yang mengambang dibatasi lebar
  maksimum 440 dp dan diletakkan di tengah.
- Teks UI Bahasa Indonesia. Uang tetap `int` rupiah; format lewat `core/money.dart`.
- Tanpa paket pihak ketiga baru untuk efek kaca. Blur memakai `BackdropFilter` / `ImageFilter.blur`
  bawaan Flutter.
- Huruf Inter (lisensi SIL OFL 1.1) **dibundel** sebagai aset di repo, tidak diunduh saat aplikasi
  jalan. Teks lisensinya didaftarkan lewat `LicenseRegistry`. SF Pro tidak boleh dipakai karena
  lisensinya hanya untuk perangkat Apple.

## 5. Pendekatan

Tiga cara dipertimbangkan dan disampaikan ke user:

| Cara | Isi | Untung | Rugi |
|---|---|---|---|
| **A (dipilih user)** | Komponen Material yang ada tetap dipakai, tampilannya diganti lewat tema, ditambah beberapa widget kaca buatan sendiri. | Sebagian besar tes tetap jalan; perilaku Android (tombol kembali, aksesibilitas, input teks) tetap normal; ringan. | Tanpa efek "cair" di tepi kaca. |
| B | Ganti ke komponen Cupertino. | Bentuk dasar mirip iPhone. | Cupertino meniru iOS lama tanpa kaca (kaca tetap harus dibuat sendiri); puluhan tes ditulis ulang; perilaku terasa asing di Android. |
| C | Cara A + paket kaca "cair" untuk menu bawah. | Paling mirip iPhone asli. | Paket masih baru, butuh mesin grafis yang lebih baru, bisa tersendat di HP kelas bawah. |

User memilih **A** ("tata ulang tampilan saja").

## 6. Bahasa visual

Nilai di bawah adalah acuan. Mockup menunjukkan hasil akhirnya. Bila keduanya berbeda, bagian ini
yang berlaku.

### 6.1 Warna

| Peran | Terang | Gelap |
|---|---|---|
| Latar dasar (canvas) | `#F2F2F7` | `#000000` |
| Teks utama (ink) | `#1D1D1F` | `#F5F5F7` |
| Teks kedua (ink2) | `#5E5E63` | `#A1A1A6` |
| Hiasan saja: chevron, placeholder ikon (ink3, bukan untuk teks) | `#AEAEB2` | `#636366` |
| Garis pemisah | `rgba(60,60,67,0.18)` | `rgba(84,84,88,0.55)` |
| Aksen (Netral) | `#1D1D1F` | `#F5F5F7` |
| Teks di atas aksen | `#FFFFFF` | `#000000` |
| Aksen lembut (latar ikon dompet) | `rgba(118,118,128,0.14)` | `rgba(255,255,255,0.12)` |
| Pil tab aktif | `rgba(0,0,0,0.07)` | `rgba(255,255,255,0.13)` |
| Jalur segmented | `rgba(118,118,128,0.14)` | `rgba(118,118,128,0.26)` |
| Isi sel form di lembar | `rgba(255,255,255,0.72)` | `rgba(255,255,255,0.07)` |
| Pemasukan | `#1F7A35` | `#30D158` |
| Hapus / error | `#C4001A` | `#FF6961` |
| Layar gelap di balik menu | `rgba(0,0,0,0.10)` | `rgba(0,0,0,0.35)` |

**Nominal di daftar:** pengeluaran memakai warna ink dengan tanda "−" (U+2212, seperti sekarang),
pemasukan hijau dengan "+", pindah dana memakai ink2 tanpa tanda. Merah tidak lagi dipakai untuk
pengeluaran; merah hanya untuk aksi hapus dan error.

### 6.2 Latar gradasi

Dua warna yang senada (permintaan user), di bagian atas layar, memudar ke warna canvas:

- Terang: elips `rgba(140,180,255,0.55)` di kiri atas dan `rgba(168,170,255,0.45)` di kanan atas.
- Gelap: `rgba(55,95,215,0.55)` dan `rgba(85,85,210,0.42)`.
- Elips besar dan lembut (±90% × 62% lebar layar), tinggi area ±520 dp, memudar penuh ke canvas di
  ±55% bawah area itu. Di mockup bentuknya dua `radial-gradient` dengan mask linear. Di Flutter boleh
  memakai `RadialGradient` berlapis.
- Latar ini statis: ikut menggulir bersama isi, atau diam di belakang. Pilihan builder; yang
  penting tidak ada animasi otomatis.

Dipakai di layar utama (empat tab), form, onboarding, layar masuk, dan layar memuat.

### 6.3 Kaca (tiga tingkat)

| Tingkat | Dipakai untuk | Terang | Gelap |
|---|---|---|---|
| **Kaca** | menu bawah, tombol bulat, pemilih bulan, chip filter, kartu saldo, tab segmented aktif | isi putih 52%, blur 22, saturasi 1,8, garis tepi 0,5 dp putih 75%, kilau tipis di tepi atas | isi `rgba(44,44,48,0.48)`, blur 22, garis tepi putih 14% |
| **Kaca kuat** | lembar form, menu popup, dialog | isi `rgba(250,250,253,0.76)`, blur 40 | isi `rgba(30,30,33,0.74)`, blur 40 |
| **Frost** | kotak daftar (dompet, transaksi, kategori), kartu pengeluaran bulan ini | putih 80%, blur 24 | `rgba(28,28,30,0.78)`, blur 24 |

Bayangan lembut hanya di kaca yang mengambang (menu bawah, lembar, menu popup).

**Aturan kinerja:** blur sungguhan (`BackdropFilter`) hanya dipakai bila ada isi yang bergerak di
belakangnya: menu bawah, bar judul ringkas, menu popup, dialog, dan lembar form. Kaca yang hanya
berada di atas latar gradasi statis (kartu saldo, tombol bulat di baris judul, kotak frost) cukup
memakai isi transparan tanpa blur, karena hasilnya terlihat sama tanpa biaya blur.

### 6.4 Huruf

- **Inter** untuk teks dan **Inter Display** (atau sumbu `opsz` di Inter variabel) untuk ukuran
  ≥ 20, dari rilis Inter 4.x.
- Semua angka uang memakai angka tabular (`FontFeature.tabularFigures()`).

| Gaya | Ukuran / tinggi baris | Tebal | Tracking | Pemakaian |
|---|---|---|---|---|
| Judul besar | 34 / 41 | 700 | −0,9 | judul layar |
| Angka utama | 52 / 60 (+ "Rp" 26, ink2) | 300 | −2 | total saldo, total di form |
| Angka kartu | 28 / 34 | 500 | −0,7 | pengeluaran bulan ini |
| Judul bagian | 20 / 24 | 600 | −0,4 | "Dompet" di Beranda |
| Judul kelompok | 15 / 20 | 600 | −0,2 | "Hari ini", "Rincian" |
| Isi | 17 / 22 | 400 | −0,2 | nilai form, menu |
| Judul baris | 17 / 22 | 500 | −0,2 | nama dompet / toko |
| Keterangan | 13 / 18 | 400 | 0 | sub-baris, catatan kaki (ink2) |
| Label tab | 11 | 500 (600 aktif) | 0,1 | menu bawah |
| Tanggal kecil | 13 | 600 | 0 | "Minggu, 20 Desember" di atas judul Beranda |

### 6.5 Bentuk dan ukuran

- Kotak daftar dan kartu: radius 24. Kartu saldo: 30. Lembar form: 38. Menu popup: 26.
- Tombol utama dan kedua: kapsul tinggi 50. Chip filter dan pemilih bulan: kapsul 44–48.
- Tombol bulat kaca: lingkaran 44 dp di dalam area sentuh 48 dp.
- Menu bawah: kapsul tinggi 62, radius 31, jarak 16 dp dari kiri/kanan dan dari bawah di atas
  inset sistem.
- Baris daftar: tinggi 62–66, ikon 34 (kotak radius 10, untuk dompet) atau 38 (bulat, untuk
  kategori/transaksi). Garis pemisah menjorok sejajar teks, tidak memanjang dari tepi kiri.

### 6.6 Ikon

Ikon Material yang sudah ikut di aplikasi, memakai varian **outlined/rounded** yang garisnya tipis
(mis. `Icons.home_outlined`, `Icons.star_rounded`). Tidak ada paket ikon baru. Peta ikon kategori
(`kCategoryIcons`) tetap memakai kunci yang sama; boleh diarahkan ke varian outlined/rounded bila
ada.

Ikon kategori di daftar memakai warna kategori itu: latar bulat dari warna kategori dengan
transparansi (±14% terang, ±22% gelap) dan glyph berwarna kategori.

## 7. Komponen bersama

Nama kelas adalah usulan. Builder boleh mengganti nama selama perannya sama.

1. **Tema** (`app/theme.dart` atau sejenisnya): `ThemeData` terang dan gelap dari token §6, termasuk
   tema untuk `FilledButton`, `TextButton`, `IconButton`, `TextField` (terisi, radius 16, tanpa
   garis), `SegmentedButton` (jalur + pil, tanpa ikon centang), `PopupMenu`, `AlertDialog`,
   `SnackBar` (kapsul mengambang di atas menu bawah), `ExpansionTile`, `ListTile`,
   `ProgressIndicator`, dan `NavigationBar`. `MaterialApp` memakai `theme`, `darkTheme`, dan
   `themeMode: ThemeMode.system`. Ikon dan warna status bar mengikuti tema.
2. **Latar gradasi**: widget yang menggambar §6.2 di belakang isi layar.
3. **Permukaan kaca**: satu widget dengan tiga tingkat (§6.3) dan pilihan blur nyala/mati.
4. **Menu bawah kaca**: `NavigationBar` yang sudah ada tetap dipakai (tes mencarinya), dengan latar
   transparan dan pil aktif, dibungkus kapsul kaca yang mengambang. Isi layar menggulir di
   belakangnya dan punya jarak bawah secukupnya supaya baris terakhir bisa digulir sampai terlihat
   penuh.
5. **Kepala layar dengan judul besar**: judul besar (34) di kiri dengan tombol bulat kaca di kanan.
   Saat digulir, muncul bar kaca ringkas di atas dengan judul kecil (17, semibold, di tengah) dan
   tombol yang sama. Judul layar harus tetap berupa teks yang bisa ditemukan tes (§10).
6. **Tombol bulat kaca**: `IconButton` dengan `tooltip` (tooltip = label aksesibilitas dan cara tes
   menemukannya).
7. **Kotak bergrup**: wadah frost radius 24 berisi baris-baris dengan garis pemisah menjorok.
   Baris di dalamnya boleh tetap `ListTile`.
8. **Baris pemilih** di form: label di kiri, nilai ink2 dan chevron di kanan (dipakai `ChoiceField`
   dan `DateTimeField`). Isian teks bebas (toko, catatan, jumlah) memakai `TextField` terisi dari
   tema.
9. **Halaman bergaya lembar**: form transaksi, dompet, dan kategori tetap halaman (route) seperti
   sekarang. Tampilannya lembar kaca kuat dengan sudut 38 di atas latar gradasi, muncul dengan geser
   dari bawah. Kepala lembar: tombol ✕ bulat kaca di kiri (tooltip "Batal", kembali seperti tombol
   kembali sekarang), judul di tengah, dan tombol kapsul terisi **"Simpan"** (tetap `FilledButton`
   bertuliskan "Simpan") di kanan. Ini menyimpang sengaja dari mockup yang memakai ✓: teks "Simpan"
   lebih jelas dan menjaga 24 tes yang mencari tombol itu. Hanya di form transaksi mode ubah (satu-
   satunya form yang sekarang punya hapus), ikon hapus (tooltip "Hapus", merah) ada di kepala lembar
   sebelum "Simpan". Form dompet dan kategori **tidak** mendapat tombol hapus baru; hapus dompet dan
   kategori tetap lewat menu ⋯.

## 8. Per layar

**Teks tetap.** Judul layar, label, dan pesan yang ada sekarang tidak diganti. Teks di mockup yang
berbeda dari aplikasi ("Transaksi baru", "Scan struk", "Pengeluaran Desember 2026") hanya contoh,
jadi tidak diikuti. Teks baru hanya tiga yang disebut di §8.2 dan §8.5.

### 8.1 Perubahan letak yang sudah dilihat user di mockup

1. Di form transaksi, **Total** tampil di atas dengan angka besar (gaya Angka utama), tepat di bawah
   pilihan jenis. Total di bawah form dihapus.
2. Di Riwayat, Dompet, dan Kategori, tombol tambah adalah **tombol "+" bulat kaca** di samping
   judul. Tombol melayang (FAB) dihapus.
3. Di Riwayat, **nama dompet pindah ke kanan di bawah nominal**. Di bawah nama toko cukup nama
   kategori (atau "Beberapa kategori"). Pindah dana tetap berjudul "BCA → GoPay" dengan sub
   "Pindah dana" dan tanpa nama dompet di kanan.
4. Menu dompet (dan menu kategori) tampil sebagai **menu kaca** di dekat tombol ⋯, dengan nama dan
   saldo dompet di kepala menu. Isinya sama dengan menu sekarang, "Hapus" berwarna merah.

### 8.2 Beranda

Urutan dari atas: tanggal kecil ("Minggu, 20 Desember", hari ini dalam id_ID), judul besar
"Beranda", tombol bulat **Akun** (tooltip "Akun") yang membuka menu berisi "Keluar".

Lalu kartu kaca saldo: "Total saldo", angka utama, teks baru "Dari N dompet aktif", dan dua kapsul:
**Tambah** (isi aksen) dan tombol Scan (kapsul kaca; teks, ikon kunci, dan ajakan "Buat dompet
dulu" / "Buat kategori dulu" tetap seperti `ScanGate` sekarang).

Lalu kartu frost "Pengeluaran bulan ini" dengan nama bulan (`formatMonth`, seperti sekarang) sebagai
keterangan, angka kartu, dan chevron. Diketuk membuka tab Riwayat pada bulan berjalan. Lalu judul bagian "Dompet" dengan tautan "Kelola" (ke tab Dompet), dan kotak bergrup
dompet aktif: ikon jenis, nama, bintang + "Dompet utama" untuk dompet utama atau nama jenisnya
untuk yang lain, dan saldo.

Teks "Masuk sebagai <email>" tetap ada sebagai keterangan kecil di paling bawah isi.

Kunci tes yang sudah ada (`total-balance`, `month-expense`, dst.) tetap dipasang pada elemen yang
setara.

### 8.3 Riwayat

Judul besar + tombol "+" (tooltip "Tambah transaksi"). Pemilih bulan berupa kapsul kaca: tombol ‹
(tooltip "Bulan sebelumnya"), "Desember 2026", tombol › (tooltip "Bulan berikutnya"). Chip filter
kaca "Semua dompet" dan "Semua kategori" (perilaku sama dengan filter sekarang, termasuk "Hapus
filter"). Daftar per tanggal: judul kelompok ("Hari ini", "Kemarin", "Jumat, 18 Desember"), lalu
kotak bergrup berisi baris transaksi (§8.1 butir 3). Pesan kosong tetap sama.

### 8.4 Kategori

Judul besar + dua tombol bulat: tambah dari template (tooltip "Tambah dari template") dan "+"
(tooltip "Kategori baru"). Pilihan Pengeluaran/Pemasukan memakai segmented. Pohon kategori dalam
kotak bergrup: induk sebagai baris biasa, sub menjorok di bawahnya. Menu per kategori: menu kaca
(§8.1 butir 4). "Diarsipkan (n)" sebagai baris frost yang bisa dibuka.

### 8.5 Dompet

Judul besar + "+" (tooltip "Dompet baru"), teks baru "Total Rp… di N dompet" (dompet aktif), kotak
bergrup dompet dengan tombol ⋯ (kunci `wallet-menu-<id>` tetap), baris frost "Diarsipkan (n)", dan
catatan kaki baru dari mockup: "Saldo dihitung dari saldo awal, lalu ditambah semua transaksi sejak
tanggal saldo awal."

### 8.6 Tambah / ubah transaksi

Halaman bergaya lembar (§7 butir 9). Judul tetap seperti sekarang: "Tambah transaksi", atau
"Ubah pengeluaran / pemasukan / pindah dana" di mode ubah (jenis tidak bisa diganti saat mengubah,
jadi judul inilah yang menunjukkan jenisnya). Lalu segmented jenis (Pengeluaran / Pemasukan / Pindah
dana, hanya saat menambah), angka besar, kotak bergrup pemilih (Tanggal, Dompet atau Dari/Ke
dompet), isian toko/penerima atau "Dari siapa", kelompok "Rincian", lalu catatan. Semua aturan
validasi dan pesan error tetap.

**Baris rincian tetap diisi langsung di tempat** (tidak ada lembar editor terpisah, tidak ada
ketukan tambahan). Setiap baris adalah satu blok ringkas di dalam kotak bergrup:
- atas: deskripsi di kiri (isian tanpa bingkai, placeholder "Deskripsi (opsional)") dan jumlah di
  kanan (isian tanpa bingkai, rata kanan, angka tabular);
- bawah: pemilih kategori sebagai baris kecil berwarna ink2 dengan ikon kategori;
- tombol hapus baris (tooltip "Hapus baris") tetap muncul dengan aturan yang sama seperti sekarang.

Kunci tes `line-category-N`, `line-amount-N`, `line-description-N`, `line-remove-N` tetap. Di bawah
baris: "Tambah baris" dan catatan kaki "Total dihitung dari jumlah semua baris."

**Angka besar** di atas menunjukkan nilai yang akan dicatat: jumlah semua baris (label "Total") untuk
pengeluaran/pemasukan, atau isi "Jumlah" (label "Jumlah") untuk pindah dana. Isian "Jumlah" pindah
dana tetap berada di kotak bergrup bersama Dari/Ke dompet. Angka besar hanya tampilan, bukan
isian.

### 8.7 Form dompet dan kategori, template, onboarding

Memakai pola yang sama: halaman bergaya lembar untuk form, kepala judul besar untuk daftar
template, kotak bergrup untuk pilihan. Onboarding ("Buat dompet pertama", "Pilih kategori") memakai
judul besar di atas latar gradasi; tombol keluar tetap tersedia sebagai tombol bulat kaca (tooltip
"Keluar").

### 8.8 Masuk dan memuat

- **Masuk:** latar gradasi penuh, "DanaSense" besar (Display, tipis), satu kalimat penjelasan, dan
  kapsul terisi aksen "Masuk dengan Google" dengan ikon.
- **Memuat:** latar gradasi, indikator memuat bergaya tipis, "Memuat data…". Layar gagal memuat
  tetap punya "Coba lagi" dan "Keluar".

## 9. Aksesibilitas dan kinerja

- Kontras teks ≥ 4,5:1 di terang dan gelap, termasuk teks di atas kaca dan di atas gradasi. Ink3
  tidak dipakai untuk teks.
- **Kontras tinggi** (`MediaQuery.highContrastOf`): semua kaca menjadi permukaan padat (tanpa
  transparansi dan blur), garis pemisah lebih tegas. Menurut dokumentasi Flutter, tanda ini hanya
  terbaca di Android 14 (API 34) ke atas; di HP yang lebih lama perilakunya hanya dibuktikan lewat
  tes widget.
- **Kurangi animasi** (`MediaQuery.disableAnimationsOf`): transisi geser/skala diganti muncul
  langsung.
- **Teks besar** sampai 200%: judul besar boleh turun ke dua baris; angka utama dan nominal
  mengecil agar muat (seperti `TrailingAmount` sekarang), tidak terpotong dan tidak meluber.
- Nominal sangat besar (mis. Rp999.999.999.999) tetap muat di kartu saldo dan baris daftar.
- Semua tombol ikon punya tooltip. Target sentuh ≥ 48 dp.
- Edge-to-edge: isi dan menu bawah menghormati inset sistem (status bar, navigasi gestur/tombol).
- Kinerja: aturan blur §6.3. Saat menggulir Riwayat yang panjang tidak boleh ada patah-patah yang
  terlihat di HP kelas menengah (dicek manual oleh user di HP-nya, §10).

## 10. Tes

- Tes widget baru untuk komponen bersama: permukaan kaca memakai blur saat diminta dan tidak memakai
  blur saat kontras tinggi; menu bawah tetap berisi `NavigationBar` dengan empat tujuan; tema
  terang/gelap dipilih dari kecerahan sistem; angka uang memakai angka tabular; nominal pengeluaran
  memakai warna ink dan pemasukan hijau.
- Tes yang ada tetap hijau. Perubahan yang diperkirakan:
  - FAB dihapus → 2 tes yang mengetuk `FloatingActionButton` 'Tambah' beralih ke tooltip
    "Tambah transaksi".
  - Ikon berganti varian → tes `find.byIcon(Icons.star / lock_outline / document_scanner)` mengikuti
    ikon baru.
  - Uraian baris Riwayat (§8.1 butir 3) mengubah bentuk hasil `describeTransaction`; tesnya
    diperbarui sesuai bentuk baru.
  - Tes `find.widgetWithText(AppBar, ...)` tetap bermakna: kepala layar tetap memakai `AppBar` (atau
    `SliverAppBar`) yang memuat judul, atau tesnya diganti ke pencari judul yang setara.
  - Tombol "Keluar" di Beranda pindah ke menu Akun → tes yang mengetuknya membuka menu dulu.
  - Baris rincian tetap memakai kunci yang sama (§8.6); tes yang mengetik ke `line-amount-N` dan
    memilih `line-category-N` tidak perlu berubah selain bila pencari label berubah.
- `flutter analyze` bersih dan `flutter test` hijau sebelum tugas mana pun ditandai selesai.
- Pemeriksaan manual oleh user di HP Android-nya: terang, gelap, teks besar, kontras tinggi (bila
  Android 14+), dan menggulir Riwayat.

**Dikirim dalam dua bagian** supaya risiko terbesar (kelancaran blur di HP user) ketahuan sebelum
semua layar diubah:
1. **Bagian 1:** tema terang/gelap, huruf Inter, latar gradasi, komponen kaca bersama, menu bawah
   kaca, kepala judul besar, dan layar **Riwayat**. Berhenti di sini: user menjalankan aplikasi di
   HP-nya dan memeriksa tampilan serta kelancaran menggulir Riwayat. Layar lain sudah ikut tema baru
   tapi belum ditata ulang.
2. **Bagian 2** (setelah user oke): Beranda, Dompet, Kategori, semua form, template, onboarding,
   masuk, dan memuat.

Keduanya di-commit ke `development` seperti biasa.

## 11. Diserahkan ke builder

- Implementasi kepala layar yang menciut (sliver sendiri, `SliverAppBar.large`, atau lainnya) dan
  dampaknya ke tes.
- Inter statis per ketebalan atau Inter variabel; yang penting ketebalan 300/400/500/600/700 dan
  ukuran display tampil benar.
- Latar gradasi ikut digulir atau diam.
- Durasi dan kurva animasi (pendek, tenang, tidak memantul).
- Pemetaan ikon Material ke varian outlined/rounded per tempat.
- Pembagian file widget bersama di `app/lib/core/` (mis. `core/theme/`, `core/widgets/glass/`).

## 12. Keputusan dalam percakapan (20 Desember 2026)

- Bahasa desain Apple; terang/gelap **ikut pengaturan HP** (user).
- Gaya **kaca (Liquid Glass)**; aksen teal **tidak dipakai** (user).
- Latar gradasi **dua warna yang mirip** (user).
- Cara **A**: tata ulang tampilan, komponen tetap (user).
- Aksen **Netral** (bawaan mockup yang user setujui dengan "Lanjut gaya kaca ini").
- Empat perubahan letak di §8.1 dan warna nominal di §6.1: ditunjukkan di mockup dan dijelaskan
  di percakapan, tidak ditolak user.

Keputusan penulis dokumen setelah pemeriksaan builder (bisa dikoreksi user saat membaca):
- Baris rincian tetap diisi di tempat dalam blok ringkas; angka besar = nilai yang dicatat (§8.6).
- Judul, label, dan pesan yang ada tidak diganti; hanya tiga teks baru (§8, §8.2, §8.5).
- Tombol hapus di kepala lembar hanya di form transaksi mode ubah (§7 butir 9).
- Dikirim dalam dua bagian, dengan pemeriksaan di HP setelah Bagian 1 (§10).
