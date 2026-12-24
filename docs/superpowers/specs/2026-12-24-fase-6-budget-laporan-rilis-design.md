# Desain Fase 6: Budget, laporan, ekspor CSV, dan rilis Android

Tanggal: 2026-12-24 · Status: disetujui user (24 Desember 2026, "Setuju, lanjutkan") · Ukuran: proyek
(3 bagian)

Dasar: `PLAN.md` (Bagian 6, 9, 10 Fase 6, 12), `CLAUDE.md`, desain v3
(`2026-12-20-desain-ui-v3-design.md`), dan percakapan 24 Desember 2026.

## 1. Tujuan dan alasan

User sudah mencatat pengeluaran lewat scan dan form manual. Fase ini menjawab dua pertanyaan yang
belum terjawab di aplikasi: "uangku habis ke mana?" dan "bulan ini masih boleh belanja berapa?".
Setelah itu aplikasinya dipasang di HP sungguhan supaya bisa dipakai setiap hari, dan datanya bisa
dibawa keluar sebagai berkas.

## 2. Keputusan user (24 Desember 2026)

| Hal | Keputusan |
| --- | --- |
| Masa budget | Diisi tiap bulan; setiap bulan mulai kosong |
| Tingkat budget | Kategori induk saja; sub-kategori ikut dihitung ke induknya |
| Cadangan data | Ekspor CSV di aplikasi; tanpa salinan database |
| Rilis | Dipasang lewat kabel USB dari laptop, tanpa akun pengembang |
| Letak Laporan | Dibuka dari kartu "Pengeluaran bulan ini" di Beranda; menu bawah tetap empat |
| "Salin dari bulan lalu" | Ada, dan hanya bekerja kalau ditekan |

## 3. Sasaran

1. User mengisi, mengubah, dan menghapus budget per kategori induk untuk bulan mana pun.
2. Terlihat sisa budget per kategori dan totalnya, dan kategori yang lewat terlihat jelas.
3. Terlihat pengeluaran per kategori untuk bulan yang dipilih, dan tren total 6 bulan.
4. Semua transaksi bisa diekspor ke satu berkas CSV yang terbuka rapi di Excel dan Google Sheets.
5. Aplikasi versi rilis terpasang di HP user, bisa login Google, dan bisa diperbarui tanpa
   kehilangan data.

## 4. Bukan sasaran

- Budget untuk sub-kategori, budget total di luar kategori, dan sisa budget yang dibawa ke bulan
  berikutnya.
- Pemberitahuan saat budget hampir habis.
- Laporan pemasukan, laporan per dompet, dan rentang tanggal bebas.
- Mengimpor CSV kembali ke aplikasi. Saldo awal dompet dan budget tidak ikut di CSV.
- Ekspor di iPhone, Play Store, dan akun distribusi terbatas.
- Kunci aplikasi dengan sidik jari atau PIN. `PLAN.md` Bagian 12 menyebutnya opsional dan user belum
  memutuskannya.

## 5. Anti-sasaran (gagal walau secara teknis jalan)

- Angka di Laporan berbeda dari Beranda atau Riwayat untuk bulan yang sama.
- CSV yang diam-diam tidak lengkap.
- Budget menghalangi pencatatan transaksi.
- Budget yang sudah diisi tertimpa oleh "Salin dari bulan lalu".
- Kunci rilis atau kata sandinya masuk ke repo atau ke percakapan.

## 6. Pilihan cara membangun

### 6.1 Letak Laporan

| | Dari kartu di Beranda (**dipilih**) | Tab kelima | Di tab Kategori |
| --- | --- | --- | --- |
| Menu bawah | Tetap | Nama tab tidak muat di HP 360 dp | Tetap |
| Mudah ditemukan | Dari kartu yang sudah biasa dilihat | Paling mudah | Grafik tersembunyi |

### 6.2 Menghitung angka

| | Satu fungsi database (**disarankan**) | View per bulan (`PLAN.md` Bagian 6) | Dihitung di HP |
| --- | --- | --- | --- |
| Batas bulan | Dikirim aplikasi, sama dengan Beranda dan Riwayat | Zona waktu tertulis tetap di database | Sama dengan Beranda |
| Data yang diunduh | Hanya jumlah per kategori | Hanya jumlah per kategori | Semua transaksi 6 bulan |

Ini mengganti `v_monthly_expense_by_category` dan `v_budget_progress` di `PLAN.md`. View harus
menetapkan zona waktu sendiri, sehingga transaksi di sekitar tengah malam akhir bulan bisa jatuh di
bulan yang berbeda dari Riwayat.

### 6.3 Menggambar grafik

| | Kotak biasa dari Flutter (**disarankan**) | `fl_chart` 1.3.2 (`PLAN.md` Bagian 4) |
| --- | --- | --- |
| Cocok untuk | Batang mendatar dan enam batang tegak | Garis, lingkaran, grafik rumit |
| Huruf besar dan pembaca layar | Ikut otomatis, seperti layar lain | Harus diatur sendiri |
| Paket baru | Tidak ada | Satu, dengan dua paket bawaannya |

`fl_chart` mendukung Flutter 3.50 dan bisa dipakai nanti kalau dibutuhkan grafik yang lebih rumit.

### 6.4 Menyimpan CSV

| | Penyimpan berkas Android lewat penghubung sendiri (**disarankan**) | Paket `share_plus` |
| --- | --- | --- |
| Tujuan | User memilih folder, termasuk Google Drive | Aplikasi mana pun, termasuk obrolan |
| Salinan sementara | Tidak ada | Data keuangan ditulis dulu ke cache |

## 7. Aturan budget

1. Budget dimiliki satu kategori pengeluaran induk untuk satu bulan, dalam rupiah bulat di atas nol.
2. Terpakai = semua pengeluaran bulan itu di kategori tersebut dan sub-kategorinya. Pindah dana tidak
   dihitung. Biaya admin dihitung di kategorinya sendiri.
3. Transaksi sebelum tanggal saldo awal dompet tetap dihitung, sama seperti di Beranda.
4. Sisa = budget dikurangi terpakai. Nol masih berarti "Sisa Rp0". Di bawah nol ditulis
   "Lewat Rp…".
5. Ringkasan di atas hanya menjumlahkan kategori yang punya budget di bulan itu. Pengeluaran di
   kategori tanpa budget terlihat di daftarnya sendiri.
6. "Salin dari bulan lalu" muncul kalau bulan sebelumnya punya budget yang belum ada di bulan ini.
   Tombol itu hanya mengisi yang kosong, dan melewati kategori yang diarsipkan.
7. Kategori yang diarsipkan tetap tampil di bulan yang punya budget atau pengeluaran di kategori itu,
   tetapi tidak bisa diberi budget baru.
8. Laporan selalu memakai susunan kategori yang sekarang. Kalau sebuah induk dijadikan
   sub-kategori, pengeluarannya ikut induk barunya, juga untuk bulan yang lalu. Budget lamanya tidak
   dihapus, hanya tidak ditampilkan, dan muncul lagi kalau kategori itu kembali menjadi induk.
9. Kategori yang punya budget tidak bisa dihapus, hanya diarsipkan. Pesan yang sudah ada dipakai:
   "Data ini sudah dipakai, jadi tidak bisa dihapus. Arsipkan saja."

## 8. Layar

### 8.1 Beranda

Kartu "Pengeluaran bulan ini" sekarang membuka Laporan, bukan Riwayat. Kalau bulan ini punya budget,
di bawah totalnya ada batang dan tulisan "Sisa budget Rp815.000" atau "Lewat budget Rp55.000", dengan
hitungan yang sama seperti ringkasan di Laporan. Kalau belum ada budget, kartunya tetap seperti
sekarang.

### 8.2 Laporan

- Alamat `/laporan`, dibuka di atas menu bawah dan bisa kembali.
- Pemilih bulan yang sama dengan Riwayat. Selalu mulai dari bulan ini.
- Pilihan **Budget** dan **Grafik**. Mulai dari Budget.
- Tarik ke bawah untuk memuat ulang.

**Budget**

- Ringkasan: sisa atau lewat, batang, dan "Terpakai … dari …". Hanya tampil kalau ada budget.
- Daftar kategori yang punya budget, urut seperti di layar Kategori. Setiap baris berisi nama, sisa
  atau lewat, batang, dan "Rp… dari Rp…".
- Daftar "Belum ada budget": kategori induk lain, dengan pengeluarannya bila ada.
- Ketuk baris untuk membuka lembar "Budget Makan & Minum": nominal, Simpan, dan "Hapus budget" kalau
  sudah ada. Lembar itu juga menampilkan pengeluaran bulan itu dan bulan sebelumnya sebagai patokan.
- Kalau belum ada budget sama sekali: "Belum ada budget untuk Desember 2026." dan daftar kategorinya.
- Batang yang lewat berwarna merah **dan** disertai ikon serta tulisan, supaya tidak bergantung pada
  warna.

**Grafik**

- "Pengeluaran per kategori": total bulan itu, lalu satu batang mendatar per kategori induk, urut
  dari yang terbesar, dengan nominal dan persennya. Persen dibulatkan; di bawah satu persen ditulis
  "<1%".
- Ketuk kategori yang punya sub-kategori untuk membuka rinciannya. Pengeluaran yang dicatat langsung
  di induk tampil sebagai "Tanpa sub-kategori".
- "Tren 6 bulan": enam batang tegak yang berakhir di bulan terpilih. Bulan terpilih berwarna hitam
  dengan nominalnya; bulan lain abu-abu, dan nominalnya tampil saat diketuk.
- Semua batang mulai dari nol. Pembaca layar membacakan nama dan nominal lengkap setiap batang.
- Tanpa pengeluaran: "Belum ada pengeluaran di Desember 2026." Trennya tetap tampil bila bulan lain
  ada isinya.

**Memuat dan gagal**: sama dengan Riwayat, yaitu tanda memuat, atau pesan dengan tombol "Coba lagi".
Bulan yang masih memuat tidak pernah menampilkan angka bulan lain.

**Pilihan tambahan dari rencana Bagian 1** (disetujui user 24 Desember 2026, "Ya, mulai")

1. Beranda mengambil total bulan ini dari hitungan yang sama dengan Laporan, supaya keduanya tidak
   bisa berbeda.
2. "Hapus budget" bertanya dulu: "Hapus budget?" / "Pengeluaran di kategori ini tidak ikut
   terhapus."
3. Kategori hanya bisa dibuka kalau sub-kategorinya punya pengeluaran di bulan itu.
4. Panjang batang per kategori dibandingkan dengan kategori terbesar, supaya yang kecil tetap
   terlihat. Persennya tetap dari total bulan itu.
5. Nominal di "Tren 6 bulan" ditulis di atas grafik bersama bulannya, "Desember 2026 ·
   Rp1.250.000". Ketuk batang lain untuk melihat bulan itu; ketuk lagi untuk kembali.
6. Pengeluaran di kategori yang belum dikenal aplikasi (dibuat dari HP lain) ditulis "Kategori
   lain", supaya jumlahnya selalu sama dengan total.
7. Kategori yang diarsipkan dan tidak punya budget tampil dengan pengeluarannya, tetapi tidak bisa
   diketuk.

### 8.3 Ekspor CSV

Menu akun di Beranda mendapat "Ekspor CSV" di atas "Keluar" (hanya di Android). Alurnya: semua
transaksi dibaca, pemilih tempat simpan Android terbuka dengan nama `danasense-2026-12-24.csv`, lalu
muncul "128 transaksi disimpan." Batal memilih tempat tidak menampilkan apa pun. Tanpa transaksi:
"Belum ada transaksi untuk diekspor."

**Pilihan tambahan dari rencana Bagian 2** (disetujui user 24 Desember 2026, "Setuju, mulai kerjakan
Bagian 2"; yang menyangkut isi berkas ada di Bagian 9)

1. Selama data dibaca, "Menyiapkan CSV…" tampil di bawah. Aplikasi tetap bisa dipakai, dan "Ekspor
   CSV" tidak bisa diketuk dua kali.
2. Berkas yang belum lengkap dihapus. Kalau tidak bisa dihapus: "CSV gagal disimpan dan berkasnya
   belum lengkap. Hapus berkas itu, lalu coba lagi."
3. Kalau user keluar dari akun selama data dibaca, tidak ada yang disimpan.

## 9. Isi CSV

- Satu baris per kategori. Struk yang dipecah menjadi beberapa baris dengan ID transaksi yang sama.
  Pindah dana satu baris.
- Kolom: `Tanggal`, `Jam`, `Jenis`, `Dompet`, `Dompet tujuan`, `Kategori`, `Sub-kategori`,
  `Keterangan`, `Toko/Penerima`, `Catatan`, `Jumlah`, `Sumber`, `No. referensi`, `ID transaksi`.
- `Jumlah` berupa angka bulat tanpa titik dan selalu positif; arahnya ada di `Jenis`.
- Tanggal `2026-12-24` dan jam `10:07` memakai waktu HP, sama dengan Riwayat. Jamnya memakai titik
  dua, bukan titik: Google Sheets dengan pengaturan Amerika membaca `10.10` sebagai angka 10,1.
- UTF-8 dengan penanda BOM, pemisah titik koma, dan akhir baris CRLF. Excel dengan pengaturan
  Indonesia membacanya langsung ke kolom, dan Google Sheets mengenalinya sendiri.
- Teks yang diawali `=`, `+`, `-`, `@`, tab, CR, LF, atau bentuk lebar `＝ ＋ － ＠` diberi tanda petik
  satu di depan. Nama toko berasal dari gambar, jadi tidak boleh berjalan sebagai rumus di Excel.
- Teks yang hanya berisi angka juga diberi tanda petik satu kalau diawali `0` atau lebih dari 15
  digit. Tanpa itu, nomor referensi yang panjang dibulatkan.
- Urut dari yang paling lama.
- Supabase hanya mengirim sebagian baris per permintaan, jadi transaksi dibaca bertahap sampai habis.
  Jumlah yang terbaca dicocokkan dengan jumlah di database; kalau berbeda, ekspor gagal dengan pesan
  dan tidak ada berkas yang dibuat.
- Pembacaan berjalan menurut ID transaksi, bukan nomor baris, supaya tidak ada yang terlewat saat HP
  lain menghapus transaksi. Baris kategori tiap transaksi juga harus sama dengan totalnya.

## 10. Perubahan database

Satu migrasi baru, `budgets_and_reports`:

1. `expense_by_category(p_bounds timestamptz[])` mengembalikan `period int, category_id uuid,
   amount bigint`: jumlah baris pengeluaran per kategori untuk setiap rentang di antara dua batas
   yang berurutan. Berjalan sebagai user, jadi RLS berlaku. Tujuh batas menghasilkan enam bulan, dan
   semua angka Laporan berasal dari satu panggilan ini.
2. Trigger pada `budgets`: kategorinya harus kategori pengeluaran induk (`DS501`), dan budget baru
   tidak boleh untuk kategori yang diarsipkan (`DS502`). Budget yang sudah ada di kategori yang
   diarsipkan tetap bisa diubah dan dihapus.
3. Hak `anon` atas fungsi baru dicabut.

Tabel `budgets`, RLS, dan aturan satu budget per kategori per bulan sudah ada sejak Fase 1. Aplikasi
menulis langsung ke tabel itu: simpan memakai *upsert*, sehingga mengirim ulang tidak menggandakan.

## 11. Perubahan aplikasi

- `features/budgets/`: model, repositori, lembar isi budget, dan tampilan Budget.
- `features/reports/`: hitungan laporan tanpa Flutter (gabungan sub ke induk, sisa, urutan, persen,
  tren), layar Laporan, dan tampilan Grafik.
- `features/export/`: penyusun CSV tanpa Flutter, pembacaan bertahap, dan penghubung ke Android.
- `MainActivity.kt`: channel `com.danasense.app/export` yang membuka `ACTION_CREATE_DOCUMENT` dan
  menulis berkasnya. Tidak ada log dan tidak ada salinan sementara. Kalau penulisan gagal di tengah,
  berkas yang belum lengkap dihapus.
- `month_strip.dart` pindah ke `core/widgets/` karena dipakai dua fitur.
- Setelah transaksi disimpan, diubah, atau dihapus, angka Laporan ikut dimuat ulang.

## 12. Rilis Android

1. User membuat kunci rilis di Terminal dengan kata sandi yang hanya user ketahui. Kunci dan berkas
   `key.properties` disimpan di luar repo atau di tempat yang diabaikan git.
2. Build rilis gagal dengan pesan yang jelas kalau kunci itu tidak ada, dan tidak memakai kunci debug.
3. User menambahkan OAuth client Android kedua di Google Cloud dengan SHA-1 kunci rilis. Client debug
   tetap ada.
4. `android:allowBackup` dimatikan, supaya sesi login tidak ikut disalin ke cadangan Google. Data
   keuangan tetap aman karena tersimpan di Supabase.
5. Pemasangan: Opsi pengembang dan Debugging USB dinyalakan, lalu `adb install -r`. Setelah selesai,
   Debugging USB sebaiknya dimatikan lagi.
6. Panduan langkah demi langkah ditulis di `docs/RILIS-ANDROID.md`, termasuk cara memperbarui versi
   dan akibatnya bila kunci hilang: aplikasi harus dihapus dan dipasang ulang, tetapi datanya tetap
   ada di cloud.

Ditambahkan saat rencana Bagian 3 disetujui (2026-12-24):

- Kunci ada di `~/DanaSense-Kunci`, di luar repo. Berkas yang hanya diabaikan git ikut terhapus oleh
  `git clean -fdx`.
- Kunci dibuat lewat `tools/release/make-key.sh`. Skrip itu tidak menampilkan kata sandi dan menolak
  mengganti kunci yang sudah ada. Kata sandi minimal 12 karakter: huruf, angka, `-`, `_`, atau titik.
- Kata sandinya juga tersimpan di `key.properties`, karena dibutuhkan saat membuat aplikasi. Orang yang
  bisa memakai akun laptop itu bisa menandatangani aplikasi sebagai DanaSense, tetapi tidak bisa membaca
  data user dengan kunci itu.
- `allowBackup` saja tidak cukup: sebagian HP Android 12+ tetap menyalin data aplikasi ke HP baru.
  `data_extraction_rules.xml` menutup cadangan cloud, pindah HP, dan pindah ke iPhone.
- Pembaruan selalu dengan `adb install -r`. `flutter install` dan `flutter run` bisa menghapus aplikasi
  yang terpasang lebih dulu.
- Satu APK untuk semua jenis HP (sekitar 61 MB).

## 13. Tes

- **Database (pgTAP)**: angka per kategori dan per bulan, batas bulan yang tepat, pindah dana tidak
  ikut, biaya admin ikut, data user lain tidak terlihat, dan aturan `DS501` serta `DS502`.
- **Hitungan (Dart)**: penggabungan sub ke induk, sisa tepat nol, lewat, tanpa budget, kategori
  diarsipkan, induk yang menjadi sub, persen, dan pergantian tahun pada tren.
- **CSV (Dart)**: titik koma, tanda petik, dan baris baru di dalam teks; rumus; struk yang dipecah;
  lebih dari satu halaman data; jumlah yang tidak cocok.
- **Layar**: mode terang dan gelap, huruf 200%, HP 320 dp, memuat, gagal, dan kosong.
- **Kesamaan angka**: total Laporan sama dengan total Beranda untuk data yang sama.
- **Di emulator**: isi budget, lewati, salin, ekspor ke penyimpanan HP, dan buka berkasnya.

## 14. Urutan pengerjaan

| Bagian | Isi | Perlu dari user |
| --- | --- | --- |
| 1 | Budget dan laporan | Izin memakai Docker sebentar untuk tes database, lalu izin memasang migrasi ke cloud |
| 2 | Ekspor CSV | Mencoba membuka berkasnya |
| 3 | Rilis | Membuat kunci, mendaftarkan SHA-1, dan menyambungkan HP |

**Selesai jika** (dari `PLAN.md`): dipakai harian 2 minggu tanpa bug yang menghilangkan data.

## 15. Terbawa dari Fase 5

Nomor referensi m-BCA sering tidak terbaca, dan dataset uji belum berisi bukti asli. Keduanya tidak
dikerjakan di fase ini, dan dicatat di `PLAN.md` Bagian 10.

## 16. Diserahkan ke pembuat

Nama kelas dan berkas, tinggi batang, bentuk tanda memuat, ukuran halaman saat membaca data ekspor,
dan kata-kata pesan galat selama mengikuti gaya layar yang sudah ada.
