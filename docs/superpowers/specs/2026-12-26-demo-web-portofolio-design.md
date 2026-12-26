# Desain demo web untuk portofolio

Tanggal: 2026-12-26 · Status: arah disetujui user (26 Desember 2026, "Demo tanpa login, lanjut ke
dokumen desain"); dokumen ini disetujui user pada hari yang sama ("Setuju, susun rencana") ·
Ukuran: sedang (1 bagian) · **Dibangun 26 Desember 2026, belum online**

Dasar: `PLAN.md`, `CLAUDE.md`, desain v3 (`2026-12-20-desain-ui-v3-design.md`), kode sampai commit
3557d2c, dan percobaan versi web pada 26 Desember 2026.

## 1. Tujuan dan alasan

User ingin DanaSense bisa dibuka lewat link di browser supaya masuk portofolio. Yang membukanya
adalah orang yang belum kenal aplikasi ini, kemungkinan perekrut atau calon klien (dugaan Claude,
belum dibantah user). Dalam satu dua menit mereka harus paham apa yang bisa dilakukan DanaSense,
tanpa memasang aplikasi dan tanpa membuat akun.

## 2. Keputusan user (26 Desember 2026)

| Hal | Keputusan |
| --- | --- |
| Yang bisa dilakukan pengunjung | Demo tanpa login, dengan data contoh |
| Login asli di web | Tidak sekarang; bisa ditambahkan nanti |
| Hasil scan di demo | Contoh yang sudah disiapkan, dan ditulis jelas begitu |
| Tempat | GitHub Pages, sekitar `keyun-github.github.io/danasense`. Claude minta izin sebelum online |

## 3. Sasaran

1. Link langsung membuka Beranda yang sudah berisi, di HP maupun laptop.
2. Pengunjung bisa mencoba semua yang bisa dilakukan di aplikasi: mencatat, mengubah, menghapus,
   dompet, kategori, budget, laporan, scan contoh, dan ekspor CSV.
3. Angkanya selalu cocok satu sama lain, seperti aplikasi asli.
4. Pengunjung tahu bahwa ini demo dan datanya karangan.
5. README di GitHub mengantar ke demo dan menulis status proyek yang benar.

## 4. Bukan sasaran

- Login Google, data asli user, dan scan dengan AI sungguhan di web.
- Tata letak khusus layar lebar. Isi tetap di tengah, paling lebar ±720 dp. "Mode layar lebar" di
  PLAN.md (melihat catatan sendiri di laptop) tetap ditunda dan tidak digantikan oleh demo ini.
- Teks bahasa Inggris di dalam aplikasi.
- Menyimpan perubahan pengunjung, statistik pengunjung, dan domain sendiri.
- Memotong foto otomatis dan menu Bagikan, yang hanya ada di Android.

## 5. Anti-sasaran (gagal walau secara teknis jalan)

- Pengunjung mengira hasil scan contoh dibaca AI saat itu juga.
- Data keuangan asli, email user, atau kunci apa pun ikut di halaman demo.
- Gambar contoh terlihat seperti bukti bank asli.
- Aplikasi Android berubah perilaku, atau ukurannya bertambah karena berkas demo.
- Layar kosong tanpa keterangan selama halaman dimuat.

## 6. Pilihan cara membangun

### 6.1 Dari mana datanya

| | Data di dalam halaman (**dipilih**) | Akun demo di Supabase | Halaman berisi gambar dan video |
| --- | --- | --- | --- |
| Yang dilihat pengunjung | Aplikasi sungguhan, langsung jalan | Aplikasi sungguhan | Bukan aplikasi |
| Risiko | Aturan database harus ditiru dan dites | Pengunjung saling mengubah data; demo mati kalau proyek gratis dijeda | Kurang meyakinkan |
| Hubungan dengan data asli | Tidak ada | Satu database dengan data user | Tidak ada |

Aplikasi sudah memisahkan layar dari penyimpanan data. Demo cukup mengganti bagian penyimpanannya,
jadi layar, hitungan, dan aturannya adalah kode yang sama dengan aplikasi Android.

### 6.2 Tempat

GitHub Pages dipilih: gratis untuk repo publik, dan kode serta demonya berada di satu tempat. Vercel
juga bisa, tetapi menambah satu tempat pengaturan tanpa manfaat untuk halaman yang tidak punya
server.

### 6.3 Scan

Hasil yang disiapkan dipilih. AI sungguhan butuh login, membagi kuota gratis user dengan orang tak
dikenal, dan mengirim foto pengunjung ke layanan AI.

## 7. Yang dilihat pengunjung

### 7.1 Saat dimuat

Berkas yang diunduh sekitar 4 MB setelah dikompresi. Selama itu tampil ikon Dompet dan "Memuat DanaSense…", mengikuti
mode terang atau gelap. Kalau setelah 20 detik belum terbuka, muncul "Belum terbuka? Coba muat ulang
halaman."

### 7.2 Beranda

```
Sabtu, 26 Desember                    (akun)
Beranda
[ Demo, data contoh ]   Lihat kode di GitHub
┌──────────────────────────────────────────┐
│ Total saldo                              │
│ Rp8.465.000                              │
│ [ + Tambah ]        [ Scan ]             │
└──────────────────────────────────────────┘
```

- Angka di gambar ini hanya contoh letak.
- Baris "Demo, data contoh" ada di atas kartu saldo. "Lihat kode di GitHub" membuka tab baru. Kalau
  teks diperbesar, keduanya turun ke baris berikutnya.
- Di bawah daftar dompet, "Masuk sebagai …" diganti "Semua data di sini karangan. Muat ulang halaman
  untuk mengembalikannya seperti awal."
- Menu akun berisi "Ekspor CSV" dan "Lihat kode di GitHub". "Keluar" tidak ada karena tidak ada
  login.

### 7.3 Scan

Dua tombol foto diganti tiga contoh yang bisa ditekan, masing-masing dengan gambar kecil:

| Contoh | Yang diperlihatkan |
| --- | --- |
| Struk minimarket | Beberapa barang dengan kategori berbeda, pajak, dan pembagian ke tiap barang |
| Bukti transfer BCA | Nama penerima, nomor rekening disamarkan, biaya admin, pengeluaran atau pindah dana |
| Bukti QRIS | Pembayaran ke toko dengan satu kategori |

- Di bawahnya: "Di demo ini hasil bacanya sudah disiapkan. Di aplikasi Android, foto struk atau bukti
  dibaca oleh AI."
- Setelah ditekan, "Membuka hasil contoh…" tampil sekitar satu detik, lalu layar Periksa yang sama
  dengan aplikasi asli. Kategori tetap dipilih pengunjung.
- Bukti yang sudah disimpan lalu dibuka lagi menampilkan "Bukti ini sudah tercatat". Struk yang
  dibuka lagi memberi peringatan mungkin ganda. Ini sama dengan aplikasi asli.
- Gambar contoh dibuat sendiri: polos, bertanda "CONTOH", tanpa logo, warna, atau tata letak bank dan
  toko asli. Nama orang dan toko karangan.

### 7.4 Ekspor CSV

Berkas langsung diunduh browser dengan nama dan isi yang sama seperti di Android.

### 7.5 Di browser

- Tombol kembali browser menutup layar yang sedang terbuka. Di percobaan ini sudah berjalan benar.
- Deretan bulan bisa digeser dengan mouse. Di percobaan ini belum bisa tanpa perbaikan.
- Memuat ulang selalu kembali ke Beranda dengan data awal, dari layar mana pun.
- Judul tab "DanaSense", ikon tab Dompet, dan pratinjau link (judul, satu kalimat, gambar) saat
  dibagikan di LinkedIn atau WhatsApp.

## 8. Data contoh

- Tanggalnya mengikuti hari ini, jadi demo tidak pernah terlihat basi. Isinya selalu sama untuk hari
  yang sama. Tidak ada transaksi bertanggal nanti.
- Dompet: BCA (utama), GoPay, dan Tunai. Saldo ketiganya selalu di atas nol, dan selalu sama dengan
  saldo awal ditambah transaksinya.
- Kategori: semua isi template D5.
- Enam bulan transaksi termasuk bulan ini: gaji tiap tanggal 1, tagihan bulanan, belanja, makan,
  transportasi, dan isi saldo GoPay. Totalnya naik turun supaya tren terlihat.
- Paling sedikit ada satu belanja yang dipecah ke beberapa kategori, satu transfer dengan biaya
  admin, dan dua pengeluaran hari ini, supaya bulan ini tidak kosong pada tanggal 1.
- Budget bulan ini dan bulan lalu untuk lima kategori induk. Bulan lalu tepat satu kategori lewat
  budget. Satu budget bulan lalu tidak ada di bulan ini, supaya "Salin dari bulan lalu" bisa dicoba.

## 9. Aturan yang harus ditiru

Aturan ini dijaga database, jadi penyimpanan demo harus menjaganya sendiri. Pesannya memakai teks
yang sama dengan aplikasi.

| Bagian | Aturan |
| --- | --- |
| Saldo | Saldo awal ditambah transaksi sejak tanggal saldo awal; pindah dana dihitung di kedua dompet |
| Dompet | Selalu tepat satu dompet utama; dompet utama tidak bisa diarsipkan atau dihapus; dompet yang dipakai tidak bisa dihapus |
| Kategori | Kategori pengeluaran aktif terakhir tidak bisa hilang; mengarsipkan induk ikut mengarsipkan sub; sub tidak bisa aktif di bawah induk yang diarsipkan; kategori yang dipakai tidak bisa dihapus |
| Transaksi | Menyimpan ulang dengan ID yang sama memperbarui, tidak menambah; dompet dan kategori yang diarsipkan tidak bisa baru dipilih; menghapus transfer ikut menghapus biaya adminnya |
| Budget | Hanya untuk kategori pengeluaran induk; kategori yang diarsipkan tidak dapat budget baru; "Salin" tidak menimpa |
| Scan | Total baris selalu sama dengan yang dibayar; nomor referensi yang sama ditolak; kategori biaya admin terakhir diingat |

## 10. Batas teknis

- Demo punya pintu masuk sendiri. Aplikasi Android tetap memakai pintu masuk yang sekarang. Layar
  yang dipakai bersama hanya bertanya "apakah ini demo?", dan jawabannya di Android selalu tidak.
- Halaman demo tidak memuat alamat Supabase, kunci, atau Client ID. Browser dilarang menghubungi
  tempat lain selain halaman demo itu sendiri. Di percobaan, larangan ini jalan dan tampilannya tidak
  berubah; tanpa larangan, halaman menghubungi `accounts.google.com`.
- Gambar contoh hanya ikut di versi web, tidak di APK.
- Semua berkas mesin tampilan ikut di halaman, tidak diambil dari server Google.
- Uang tetap bilangan bulat rupiah.
- Tidak ada perubahan database atau server.

## 11. Menjadikannya online

1. Setiap perubahan di `main` menjalankan semua tes aplikasi, membuat halaman demo, lalu memasangnya.
   Kalau ada tes gagal, demo lama tetap terpasang.
2. Sekali saja, user membuka **Settings → Pages** di repo dan memilih **GitHub Actions** sebagai
   sumbernya. Langkah ini tidak bisa dilakukan Claude.
3. Sebelum itu, Claude mengirim gambar hasil akhirnya dan minta izin. Setelah online, siapa pun yang
   punya link bisa membukanya.

## 12. README

- Paling atas: satu kalimat tentang DanaSense, link demo, dan tiga gambar (Beranda, Laporan, Periksa
  struk) dari demo.
- Daftar fitur dan teknologi singkat, lalu struktur repo yang sudah ada.
- Status sesuai PLAN.md. Yang masih terbuka ditulis apa adanya: akurasi scan belum diukur, dan rilis
  Android belum ditutup.
- Bahasanya seperti sekarang: pembuka bahasa Inggris, sisanya bahasa Indonesia.

## 13. Pengujian

- Setiap aturan di Bagian 9 punya tes.
- Data contoh dites pada beberapa "hari ini": tanggal 1, tanggal 31, 29 Februari, dan pergantian
  tahun. Yang dites: semua janji di Bagian 8.
- Total di Beranda, Riwayat, dan Laporan sama untuk bulan yang sama.
- Aplikasi biasa: tidak ada baris demo, menu "Keluar" tetap ada, dan Scan tetap punya dua tombol
  foto. Semua tes yang sudah ada (958) tetap lulus.
- Halaman jadi dibuka di browser sungguhan, ukuran HP dan laptop, terang dan gelap: tambah
  transaksi, scan ketiga contoh, ekspor CSV, tombol kembali, dan geser bulan. Tidak ada galat di
  konsol selain satu catatan bahwa skrip Google diblokir, dan tidak ada hubungan ke luar.

## 14. Selesai jika

Link demo terbuka di HP dan laptop user, semua butir Bagian 13 lulus, dan README menunjuk ke link
itu.

## 15. Yang aku putuskan sendiri (boleh dikoreksi)

- Letak dan teks tanda demo (7.2), serta kalimat di layar Scan (7.3).
- Tiga jenis contoh scan dan isi data contoh (7.3, 8).
- Pratinjau link untuk LinkedIn dan WhatsApp (7.5).
- Larangan menghubungi tempat lain (10).
- Demo dipasang dari `main`, bukan `development` (11).

Ditambahkan lewat rencana (`docs/superpowers/plans/2026-12-26-demo-web-portofolio.md`, disetujui user
dengan "Mulai Native"):

- Gambar ketiga contoh scan digambar oleh demo sendiri, bukan disimpan sebagai berkas gambar. Dengan
  begitu tanggalnya ikut hari ini dan isinya selalu sama dengan hasil bacanya.
- Tombol kembali browser di "Periksa struk" menutup layar tanpa bertanya "Buang hasil scan?". Tombol ✕
  tetap bertanya.
- Biaya admin isi saldo GoPay bulanan masuk ke "Lain-lain", jadi contoh BCA langsung memakai kategori
  itu untuk biaya adminnya.
- Pengecekan di browser sungguhan dijalankan Claude sebelum minta izin online, bukan oleh GitHub di
  setiap perubahan. GitHub menjalankan `flutter analyze` dan semua tes aplikasi.

## 16. Diserahkan ke pembuat

Nama berkas dan kelas, cara menyusun penyimpanan demo, nominal dan nama toko, cara menggambar contoh,
serta susunan tes.
