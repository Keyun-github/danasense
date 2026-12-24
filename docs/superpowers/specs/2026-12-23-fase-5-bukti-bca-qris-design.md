# Desain Fase 5: Bukti transfer BCA dan QRIS

Tanggal: 2026-12-23 · Status: disetujui user (23 Desember 2026, "Setuju, lanjutkan") · Ukuran: proyek (2 bagian)

Dasar: `PLAN.md` (Bagian 6, 7C, 7D, 8, 10 Fase 5), `CLAUDE.md`, desain Fase 4
(`2026-12-23-fase-4-scan-struk-design.md`), dan percakapan 23 Desember 2026.

## 1. Tujuan dan alasan

User membagikan atau memilih screenshot bukti transfer BCA atau QRIS, AI membacanya, user memeriksa,
lalu transaksi tersimpan. Bukti yang sama tidak bisa tercatat dua kali.

Seperti di Fase 4, hasil AI selalu berupa draf dan user yang menentukan nilai akhirnya.

## 2. Keputusan user (23 Desember 2026)

| Hal | Keputusan |
| --- | --- |
| D2: biaya admin | Kategori tetap: dipilih sekali, dipakai otomatis, bisa diganti di layar Periksa |
| D6: nomor rekening penerima | Disamarkan, hanya 4 digit terakhir yang disimpan; nama lengkap |
| D8: transfer yang diterima | Dicatat manual; scan hanya untuk uang keluar dan pindah dana |
| Layar | Layar "Periksa bukti" sendiri |
| Contoh asli | Ada m-BCA, myBCA, dan QRIS; KlikBCA belum ada |
| Akurasi struk (D7) | Belum diukur; Fase 5 berjalan dulu |

## 3. Sasaran

1. Tombol Scan menerima struk, bukti BCA, dan bukti QRIS. Jenisnya dikenali otomatis.
2. Bukti BCA dan QRIS diperiksa di layar "Periksa bukti". Nilai yang disimpan ke transaksi bisa diubah.
3. Bukti BCA dicatat sebagai pengeluaran atau pindah dana, dengan biaya admin sebagai pengeluaran
   terpisah.
4. Bukti yang nomor referensinya sudah tercatat ditolak.
5. Bukti yang statusnya bukan "Berhasil" hanya tersimpan setelah user mengonfirmasi.
6. Di Android, gambar bisa dikirim langsung dari menu Bagikan aplikasi bank atau galeri.

## 4. Bukan sasaran

- Transfer yang diterima dari orang lain, bukti dari bank selain BCA, dan bukti berbentuk PDF.
- Menu Bagikan di iPhone. Perlu Xcode dan akun Apple Developer.
- Menebak apakah transfer itu pindah dana, dan menebak dompet atau kategori.
- Memecah bukti ke beberapa kategori di layar Periksa. Setelah disimpan, user bisa memecahnya lewat
  "Ubah transaksi" di Riwayat, yang sudah mendukung banyak baris.
- Membagikan beberapa gambar sekaligus.

## 5. Anti-sasaran (gagal walau secara teknis jalan)

- Satu pembayaran tercatat dua kali tanpa user diberi tahu.
- Nomor rekening lengkap tersimpan di database atau log.
- Transfer yang gagal tercatat sebagai pengeluaran tanpa konfirmasi.
- Biaya admin hilang, atau ikut tercampur ke nominal transfer.
- Pencatatan struk dan pencatatan manual yang sudah jalan menjadi rusak.
- Aplikasi lain bisa membuat DanaSense mengirim berkas milik DanaSense sendiri ke AI.

## 6. Pilihan cara membangun

### 6.1 Layar

| | Layar "Periksa bukti" (**dipilih**) | Isi otomatis form Tambah |
| --- | --- | --- |
| Pengerjaan | Satu layar baru | Lebih cepat |
| Foto, biaya admin, tanda ragu | Ada tempatnya | Harus ditambahkan ke form manual |
| Risiko ke pencatatan manual | Tidak tersentuh | Ikut berubah |

### 6.2 Menu Bagikan

`PLAN.md` menyebut paket `receive_sharing_intent`. Setelah kodenya dibaca (versi 1.9.0), saran saya
diganti dengan **penghubung kecil buatan sendiri** di `MainActivity.kt`:

| | Penghubung sendiri (**disarankan**) | `receive_sharing_intent` 1.9.0 |
| --- | --- | --- |
| Foto | Dibaca langsung ke memori | Disalin ke cache dengan nama dari aplikasi pengirim, dan nama berkasnya ditulis ke log |
| Sumber | Hanya `content://` dari aplikasi lain | Juga menerima alamat berkas langsung |
| iPhone | Tidak menyentuh iOS | Butuh ekstensi dan pengaturan iOS baru yang belum bisa diuji |
| Pemeliharaan | Tanggung jawab kita, sekitar 60 baris Kotlin | Diurus pihak lain |

## 7. Alur dan layar

### 7.1 Layar Scan

- Judul menjadi "Scan", tombolnya "Foto struk atau bukti" dan "Pilih dari galeri".
- Aplikasi mengirim `doc_type_hint: auto`. Eval Fase 2 memakai hint yang sama untuk ke-19 dokumennya.
- Hasil `receipt` membuka "Periksa struk" seperti sekarang. Hasil `bca_transfer` dan `qris_payment`
  membuka "Periksa bukti".
- Hasil `unknown`: "Ini tidak terlihat seperti struk, bukti transfer BCA, atau bukti QRIS. Coba foto
  yang lebih jelas atau catat manual."
- Pesan galat yang menyebut "struk" diubah menjadi "foto", misalnya "Pembaca foto sedang sibuk."

**Bukti sudah tercatat.** Bila server mengirim `ALREADY_RECORDED`, layar Periksa tidak dibuka. Yang
tampil: "Bukti ini sudah tercatat. Cek di Riwayat." dengan tombol "Buka Riwayat" dan "Scan yang lain".
"Buka Riwayat" membuka bulan dari bukti itu; form yang masih terbuka di bawah layar Scan ikut ditutup.

### 7.2 Layar Periksa bukti

```
 ✕            Periksa bukti         [Simpan]

               Rp250.000  ✎
             Lihat foto bukti

      [ Pengeluaran ]   Pindah dana

 Penerima                       Budi Santoso
 Rekening                       BCA ••••1234
 Tanggal                 23 Des 2026 12.40  ›
 Dompet                    BCA · Rp1.200.000 ›
 Kategori                    Pilih kategori ›

 Biaya admin          Rp2.500 · Biaya bank  ›
 No. referensi            2612231240…0042   ›

 Catatan (opsional)
```

| Baris | Pengeluaran BCA | Pindah dana BCA | QRIS |
| --- | --- | --- | --- |
| Pilihan jenis | Ya, terpilih di awal | Ya | Tidak ada; selalu pengeluaran |
| Penerima | "Penerima" | Tidak ada; penerimanya user sendiri | "Toko" |
| Rekening | Bila terbaca | Bila terbaca | Tidak ada |
| Dompet | "Dompet" | "Dari dompet" dan "Ke dompet" | "Dompet" |
| Kategori | Wajib | Tidak ada | Wajib |
| Biaya admin | Selalu tampil | Selalu tampil | Tidak ada |

- **Nominal** tidak termasuk biaya admin. Ketuk untuk mengubah.
- **Rekening** hanya untuk dibaca, supaya user mengenali tujuannya. Tidak ikut tersimpan di transaksi.
- **Biaya admin** Rp0 tampil sebagai "Tidak ada" dan tetap bisa diisi, karena AI bisa melewatkannya.
  Ketuk untuk membuka lembar berisi jumlah dan kategori.
- **No. referensi** bisa diubah atau dikosongkan. Bila tidak terbaca: "Tidak terbaca".
- **Catatan** awalnya berisi berita transfer.
- **Pindah dana** dengan hanya satu dompet aktif: "Pindah dana butuh minimal dua dompet aktif." dan
  tombol "Buat dompet". Isi layar tidak hilang saat user kembali.
- Berpindah antara Pengeluaran dan Pindah dana tidak menghapus isian yang lain.
- Peringatan "Waktu ini sebelum saldo awal …" berlaku juga di sini, untuk kedua dompet.

**Status bukan "Berhasil"** (`TRANSFER_NOT_SUCCESS`), merah dengan ikon:
"Status di bukti: Sedang diproses. Simpan hanya kalau uangnya sudah terkirim." dengan tombol "Uangnya
sudah terkirim". Setelah diketuk, tombolnya menjadi "Batalkan". Bila statusnya tidak terbaca:
"Status tidak terbaca di bukti." dengan tombol yang sama.

**Tanda kuning** seperti di Fase 4 untuk nominal, tanggal, dan nomor referensi yang diragukan AI. Tidak
mengunci Simpan, dan hilang setelah nilainya dibuka lalu ditutup.

**Kemungkinan dobel** (`POSSIBLE_DUPLICATE`): "Bukti ini mungkin sudah dicatat." Tidak mengunci Simpan.

**Urutan pesan saat Simpan terkunci:** nominal, status, dompet, dompet tujuan atau kategori, kategori
biaya admin.

**Keluar, simpan gagal, dan menyimpan ulang** sama seperti "Periksa struk": konfirmasi buang, semua
isian tetap ada setelah gagal, ID yang sama dipakai lagi, dan batas tunggu 30 detik.

### 7.3 Nilai awal bila AI tidak lengkap

| Dari AI | Di layar |
| --- | --- |
| Nominal kosong atau 0 | Kosong, user mengisi |
| Tanggal kosong | Waktu sekarang, bertanda kuning |
| Penerima atau toko kosong | Kosong; boleh disimpan kosong |
| Nama lebih dari 80 huruf, berita lebih dari 200 huruf | Dipotong |
| Biaya admin minus | Dianggap 0 |
| Biaya admin pada QRIS | Diabaikan; nominal QRIS sudah yang dibayar |

### 7.4 Kategori biaya admin

- Pertama kali ada biaya admin, user memilih kategorinya. Pilihan itu disimpan di database bersama
  transaksinya, lalu terisi otomatis di bukti berikutnya, juga setelah ganti HP.
- Bila user menggantinya di layar Periksa, **pilihan terakhir menjadi kategori tetap yang baru**.
- Bila kategori itu diarsipkan atau dihapus, user diminta memilih lagi. Begitu juga bila kategori tetap
  gagal dimuat, tanpa pesan galat.

### 7.5 Menu Bagikan (Android)

DanaSense muncul di menu Bagikan untuk satu gambar, dengan nama "Scan di DanaSense". Setelah dipilih,
foto diperkecil dan langsung dibaca, sama seperti memilih dari galeri.

| Keadaan | Yang terjadi |
| --- | --- |
| Aplikasi tertutup | Dibuka, menunggu data dimuat, lalu membaca |
| Belum login, atau belum punya dompet/kategori | "Selesaikan dulu pengaturan awal, lalu bagikan lagi." Foto dibuang |
| Form lain sedang terbuka | Scan terbuka di atasnya; isi form masih ada setelah scan selesai |
| Sedang membaca foto lain | Pembacaan lama dibatalkan, foto baru dibaca |
| Sedang di layar Periksa | "Buang hasil scan?" "Batal" mempertahankan yang lama dan membuang foto baru |
| Sedang menyimpan | "Tunggu sampai selesai disimpan, lalu bagikan lagi." |
| Bukan gambar, rusak, atau lebih dari 20 MB | "Foto tidak bisa dibaca. Coba foto lain." |
| Dua foto dibagikan berurutan | Hanya yang terbaru yang dibaca |

Mengetuk ikon DanaSense saat kamera atau galerinya terbuka menutup kamera atau galeri itu (akibat
`singleTask`, §11).

## 8. Server

### 8.1 Edge Function `extract-document`

- **Samarkan rekening** sebelum hasil disimpan dan dikirim: `transfer.to_account` menjadi `••••` dan 4
  digit terakhir. Nomor yang sama di nama penerima atau berita ikut disamarkan, juga bila ditulis
  dengan spasi atau tanda hubung.
- **Nomor referensi** dibandingkan tanpa spasi, terhadap semua transaksi user:

| Nomor referensi | Nominal | Peringatan |
| --- | --- | --- |
| Sama | Sama | `ALREADY_RECORDED` (baru); ditolak |
| Sama | Berbeda | `POSSIBLE_DUPLICATE` |
| Berbeda atau tidak ada | Sama, dalam ±5 menit | `POSSIBLE_DUPLICATE` |

  Baris kedua ada karena sebagian aplikasi QRIS mungkin memakai nomor pendek yang bisa berulang.
- **Cek waktu dan nominal** tidak lagi membandingkan nama, juga untuk struk, dan ikut mencari pindah
  dana. Alasannya: struk toko dan bukti QRIS untuk pembayaran yang sama sering menulis nama toko dengan
  cara berbeda.
- Cek referensi hanya untuk bukti BCA dan QRIS. Bila cek ini gagal karena database, user tetap mendapat
  hasil bacanya; database masih menolak saat disimpan.
- Batas harian, gate, batas waktu, log, dan kode galat tidak berubah.

### 8.2 Prompt

Prompt `2026-12-19.3` sudah punya aturan untuk BCA dan QRIS. Prompt hanya diubah bila contoh asli
menunjukkan salah baca, dan setiap perubahan diuji ulang dengan eval seluruh dataset, termasuk struk.

Satu hal yang diperiksa lebih dulu di contoh m-BCA asli: apakah tahunnya tercetak. Bila tidak, server
memakai tahun yang membuat tanggalnya paling baru tetapi tidak di masa depan.

### 8.3 Database (satu migrasi baru)

- **`transactions.related_transaction_id`**: menautkan biaya admin ke transfernya. Menghapus transfer
  ikut menghapus biaya adminnya; menghapus biaya admin saja tidak menghapus transfernya. Pemiliknya
  harus sama.
- **Tabel `user_settings`**: satu baris per user, berisi `admin_fee_category_id`. RLS hanya untuk
  pemiliknya, dan kategorinya harus milik user yang sama. Menjadi kosong bila kategorinya dihapus.
- **RPC `save_proof_transaction`** (`security invoker`), semuanya atau tidak sama sekali:
  1. Mengunci hasil scan milik user dan menandainya `saved` beserta `final_json`.
  2. Mencatat pengeluaran (satu baris) atau pindah dana. `source` diambil dari jenis dokumen di hasil
     scan, bukan dari aplikasi.
  3. Mengisi `reference_no` tanpa spasi, dan `extraction_id`.
  4. Bila ada biaya admin: mencatat pengeluaran "Biaya admin transfer" dari dompet dan waktu yang sama,
     menautkannya, dan memperbarui `user_settings`.

  Aman diulang dengan ID yang sama, juga bila user mengganti jenis atau menghapus biaya admin di antara
  dua percobaan: transaksi lama dari hasil scan itu diganti seluruhnya.

| Kode | Arti |
| --- | --- |
| `22023` | Isian kurang, hasil scan bukan bukti BCA/QRIS, QRIS dicatat sebagai pindah dana, atau QRIS dengan biaya admin |
| `P0002` | Hasil scan tidak ada atau milik user lain |
| `23505` | Nomor referensi sudah dipakai transaksi lain, bukti sudah dicatat dengan ID lain, atau ID milik transaksi lain |
| `DS101`, `DS202`, `DS203`, `DS303` | Seperti di Fase 3 |

  Pesan `23505` di aplikasi: "Bukti atau nomor referensi ini sudah tercatat. Cek di Riwayat. Kalau ini
  pembayaran lain, kosongkan No. referensi." Nomor yang sudah dipakai selalu ditolak saat disimpan, juga
  bila nominalnya berbeda.
- **Data lama:** satu bukti BCA yang pernah discan saat uji Fase 4 masih memuat nomor rekening lengkap di
  `extractions`. Migrasi ini ikut menyamarkannya.
- `final_json` bukti berisi jenis dokumen, jenis transaksi, penerima atau toko, tanggal, nominal, biaya
  admin, dan nomor referensi. `score-scans` tetap hanya menghitung struk.

## 9. Riwayat

- Transfer dan biaya adminnya tampil sebagai dua transaksi.
- Saat menghapus transaksi dari bukti BCA, pesan konfirmasinya ditambah: "Biaya adminnya, kalau ada,
  ikut terhapus."
- Setelah dihapus, bukti yang sama bisa discan lagi.
- Mengubah transfer lewat Riwayat tidak mengubah biaya adminnya.

## 10. Foto dan privasi

- Aturan foto Fase 4 tetap berlaku: diperkecil, metadata dibuang, hanya ada di memori.
- Foto bukti yang dikirim ke Groq masih memuat nomor rekening lengkap. Yang disamarkan adalah hasil
  bacanya.
- Penghubung menu Bagikan hanya menerima gambar lewat `content://` dan menolak berkas milik DanaSense
  sendiri. Tidak ada izin penyimpanan baru.
- Contoh asli untuk uji disimpan di `tools/eval/dataset/`, yang tidak masuk repo. Claude melihat gambarnya
  untuk membuat draf ground truth, dan eval mengirimkannya ke Groq.

## 11. Batasan teknis

- `launchMode` Android berubah dari `singleTop` ke `singleTask`, supaya gambar yang dibagikan masuk ke
  aplikasi yang sudah terbuka, bukan membuka salinan kedua. Login Google, kamera, dan galeri harus dicoba
  ulang di emulator setelah perubahan ini.
- Tidak ada paket Flutter baru.
- Tampilan memakai komponen dan warna desain v3 yang sudah ada. Teks 200% tidak memotong nominal.
- KlikBCA hanya teruji dengan satu contoh buatan sampai ada bukti asli.

## 12. Pengujian

- **Deno:** penyamaran (biasa, berspasi, di nama dan berita, kurang dari 5 digit); tabel §8.1; cek
  referensi yang gagal; nomor rekening tidak pernah muncul di log.
- **pgTAP:** pengeluaran, pindah dana, dan QRIS; biaya admin tertaut dan ikut terhapus; aman diulang
  setelah jenis berubah atau biaya dihapus; referensi yang sama ditolak antar jenis dokumen; data user
  lain ditolak; tidak ada sisa bila gagal di tengah; saldo dompet benar; data lama tersamarkan.
- **Unit dan widget Dart:** nilai awal §7.3; tabel §7.2; urutan pesan; konfirmasi status; kategori tetap;
  kategori yang diarsipkan; simpan gagal lalu diulang; tabel §7.5; teks 200%; mode gelap.
- **Eval:** ground truth mendapat `admin_fee` opsional. Contoh asli minimal 4 m-BCA, 3 myBCA, dan 3 QRIS,
  termasuk minimal satu dengan biaya admin.
- **Di emulator:** alur penuh dengan data palsu, ditonton user, termasuk membagikan gambar dari galeri.

## 13. Urutan kerja

1. **Bagian 1, server:** user menaruh contoh asli, Claude membuat draf ground truth, user memeriksa dan
   menjalankan eval. Lalu migrasi, RPC, dan perubahan Edge Function. Pemasangan ke cloud menunggu izin
   user.
2. **Bagian 2, aplikasi:** layar Periksa bukti, penolakan bukti dobel, menu Bagikan, lalu uji dengan
   bukti asli.

Tes pgTAP butuh Docker. Docker dinyalakan hanya dengan izin user dan dimatikan lagi setelah tes.

## 14. Selesai jika

1. Semua tes lulus.
2. Semua bukti di dataset uji terbaca: jenis, nominal, biaya admin, tanggal, dan nomor referensi benar.
3. Bukti asli yang sama ditolak saat discan kedua kali.
4. Minimal satu bukti dari tiap jenis yang user punya tercatat dari HP atau emulator dengan saldo yang
   benar, dan minimal satu di antaranya lewat menu Bagikan.

## 15. Keputusan pembuat (boleh dikoreksi user)

- Bukti BCA selalu dimulai sebagai Pengeluaran.
- Pilihan terakhir untuk kategori biaya admin menjadi kategori tetap yang baru.
- Nomor rekening yang disamarkan tampil saat memeriksa, tetapi tidak di Riwayat.
- Penerima tidak ditampilkan untuk Pindah dana.
- Satu bukti satu kategori saat memeriksa; dipecah lewat Riwayat bila perlu.
- Menghapus transfer ikut menghapus biaya adminnya.
- Menu Bagikan memakai penghubung sendiri, bukan `receive_sharing_intent` (§6.2).
- QRIS yang gagal tidak ditandai, karena AI belum membaca status pada bukti QRIS.

Diserahkan ke pembuat: nama kelas dan berkas, ikon, animasi, dan bentuk persis lembar biaya admin.
