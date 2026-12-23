# Desain Fase 4: Scan struk

Tanggal: 2026-12-23 · Status: disetujui user (23 Desember 2026, "Setuju, lanjutkan") · Ukuran: proyek (2 bagian)

Dasar: `PLAN.md` (Bagian 7B, 8, 10 Fase 4), `CLAUDE.md`, desain tampilan v3
(`2026-12-20-desain-ui-v3-design.md`), hasil eval Fase 2 (`tools/eval/RESULTS.md`), dan percakapan
23 Desember 2026.

## 1. Tujuan dan alasan

User memotret struk, AI membacanya, user memeriksa dan mengoreksi, lalu transaksi tersimpan dengan
kategori per barang. Mencatat struk 30 barang tidak perlu lagi mengetik 30 baris.

AI bisa salah baca. Kata user: *"user masih bisa mengganti nilai yang sudah di tuliskan oleh ai.
Karena user kan pasti sudah tau kalau harga yang mereka bayarkan."* Karena itu **total yang dibayar
user jadi patokan**, dan hasil AI selalu berupa draf yang bisa diubah.

## 2. Keputusan user (23 Desember 2026)

| Hal | Keputusan |
| --- | --- |
| D1: pajak, service, diskon | Dibagi proporsional ke tiap barang |
| Model AI | Groq Qwen 3.8 27B dulu; target D7 diukur di akhir fase dengan minimal 10 struk asli |
| Layar periksa | Layar khusus struk (pilihan A), bukan form Tambah yang terisi |
| Koreksi | Semua nilai dari AI bisa diubah |
| Angka tidak cocok | Dua jalan: perbaiki angka yang salah, atau "Pakai total ini" (selisih dibagi ke tiap barang) |

Baris terakhir melonggarkan `PLAN.md` §8, yang sebelumnya memblokir simpan sampai semua angka cocok.

## 3. Sasaran

1. Tombol **Scan** di Beranda membuka layar Scan. Kunci "Buat dompet dulu" / "Buat kategori dulu"
   tetap seperti sekarang.
2. Foto lewat kamera dengan potong otomatis, atau pilih dari galeri.
3. Hasil baca AI tampil di layar **Periksa struk**. Setiap nilai bisa diubah, barang bisa ditambah
   dan dihapus.
4. Banyak barang bisa diberi kategori sekaligus.
5. Yang diragukan AI dan yang tidak cocok ditandai dengan jelas.
6. Transaksi tersimpan dengan jumlah baris **tepat sama** dengan total yang dibayar.
7. Akurasi AI bisa diukur dari pemakaian nyata (D7).

## 4. Bukan sasaran

- Bukti transfer BCA, QRIS, biaya admin, dan menu Bagikan (Fase 5). Dokumen jenis ini ditolak dengan
  pesan yang jelas.
- Saran kategori otomatis (keputusan final di `PLAN.md` §2).
- Struk pemasukan, satu struk dari beberapa dompet, satu scan berisi beberapa foto atau beberapa
  struk.
- Antrean scan saat offline.
- Menampilkan ulang rincian pajak, jumlah, dan harga satuan setelah transaksi disimpan.
- Rilis iOS. Kode tetap harus bisa dibangun untuk iOS.

## 5. Anti-sasaran (gagal walau secara teknis jalan)

- Total transaksi atau saldo dompet berbeda dari yang dibayar user.
- Angka salah baca tersimpan tanpa user diberi tanda.
- Foto struk tertinggal di server, di log, atau di penyimpanan aplikasi.
- Foto asli di galeri user terhapus atau berubah.
- Kunci API ada di aplikasi, repo, atau log.
- User kehilangan hasil koreksinya karena salah ketuk atau koneksi putus.
- Memeriksa struk panjang lebih lama daripada mengetiknya.

## 6. Pilihan cara membangun

| | Layar khusus struk (**dipilih**) | Form Tambah yang terisi |
| --- | --- | --- |
| Harga barang | Sama dengan struk | Sudah termasuk pajak |
| Kategori | Banyak barang sekaligus | Satu per satu |
| Salah baca | Selisih terlihat | Selisih tersamar |
| Pengerjaan | Lebih lama | Lebih cepat |

Alasan: uji Fase 2 menemukan salah baca 32.900 menjadi 32.000 di struk 33 barang. Kesalahan seperti
itu hanya mudah ditemukan bila harga di layar sama dengan yang tercetak.

Pembagian pajak dihitung **di aplikasi**, bukan di database: layar perlu menghitung ulang setiap kali
user mengubah angka, dan database sudah menolak transaksi yang jumlah barisnya tidak sama dengan
total (`DS301`).

## 7. Alur dan layar

### 7.1 Layar Scan (`/scan`)

Satu rute dengan empat keadaan: pilih foto, membaca, gagal, periksa. Tidak ada data yang dikirim
antar rute.

**Pilih foto.** Lembar berjudul "Scan struk" dengan dua tombol besar, "Foto struk" dan "Pilih dari
galeri", lalu teks kecil: "Foto dikirim ke layanan AI untuk dibaca. DanaSense tidak menyimpan
fotonya."

- Android: "Foto struk" memakai pemindai dokumen ML Kit (1 halaman, tanpa impor galeri). Bila
  pemindai tidak tersedia di HP itu, pakai kamera biasa.
- iOS: "Foto struk" memakai kamera biasa.
- User membatalkan kamera atau galeri: kembali ke keadaan ini tanpa pesan.

**Membaca.** Foto kecil, "Membaca struk…", dan tombol ✕ untuk membatalkan. Hasil yang datang setelah
dibatalkan diabaikan.

**Gagal.** Pesan sesuai tabel §8.3 dengan tombol "Coba lagi" (memakai foto yang sama), "Foto ulang",
dan "Catat manual" (membuka Tambah transaksi).

### 7.2 Layar Periksa struk

```
 ✕          Periksa struk          [Simpan]

               Rp92.900  ✎
      ⚠ Barang + pajak Rp92.000, kurang Rp900
         [Pakai total Rp92.900]
              Lihat foto struk

 Toko                         Warung Sari  ›
 Tanggal                 23 Des 2026 12.40  ›
 Dompet                      BCA · Rp1.2jt  ›

 Barang (2)
 ○ Nasi ayam   2 × 25.000          50.000
   Makan di luar
 ● Shampo                          32.000
   Belum ada kategori
 + Tambah barang

 Pajak                             10.000  ›

 Catatan (opsional)

 ┌───────────────────────────────────────┐
 │ 1 barang dipilih       Pilih kategori │
 └───────────────────────────────────────┘
```

**Total.** Nilai awal dari AI. Ketuk untuk mengubah.

**Status di bawah total**, dihitung ulang setiap ada perubahan.
`selisih = total − (Σ barang + pajak + service + pembulatan − diskon)`:

| Keadaan | Tampilan | Simpan |
| --- | --- | --- |
| Total kosong atau 0 | "Isi total yang kamu bayar." | Terkunci |
| Selisih paling banyak Rp100 | Hijau, "Cocok dengan struk" | Terbuka |
| Selisih lebih dari Rp100 | Merah, "kurang Rp…" atau "lebih Rp…", dan tombol "Pakai total Rp…" | Terkunci |
| User mengetuk "Pakai total" | "Selisih Rp… dibagi ke tiap barang" dan tombol "Batalkan" | Terbuka |

Persetujuan "Pakai total" hanya berlaku untuk selisih saat itu. Kalau angka diubah dan selisihnya
berganti, user harus menyetujui lagi.

**Barang.**
- Ketuk lingkaran untuk memilih. Ketuk bagian lain untuk membuka "Ubah barang": nama, jumlah, harga
  (subtotal baris seperti di struk), kategori, dan "Hapus barang".
- "2 × 25.000" hanya tampil bila hasil kalinya sama dengan harga baris. Selain itu cukup "2 ×".
- Jumlah boleh desimal (0,375 kg), maksimal 3 angka di belakang koma.
- "Tambah barang" membuka lembar yang sama dalam keadaan kosong.

**Bar kategori** selalu terlihat di bawah.
- Tidak ada yang dipilih: "Kategori untuk semua barang".
- Ada yang dipilih: "n barang dipilih · Pilih kategori". Setelah kategori dipilih, pilihan
  dikosongkan.
- Jalur tercepat untuk struk campuran: beri semua barang satu kategori, lalu pilih yang berbeda.

**Pajak & potongan.** Hanya nilai yang bukan 0 yang tampil. Ketuk untuk membuka satu lembar berisi
Pajak, Service, Diskon, dan Pembulatan. Bila semuanya 0, tampil satu baris "Pajak & diskon: tidak
ada". Pembulatan boleh negatif.

**Tanda kuning** (ikon dan teks, bukan warna saja) untuk total, tanggal, atau daftar barang dengan
keyakinan AI di bawah 0,8; tanggal yang mencurigakan; dan barang yang jumlah × harga satuannya tidak
cocok. Tanda hilang setelah user membuka lalu menutup nilai itu, karena berarti sudah diperiksa. Tanda untuk
seluruh daftar barang hilang setelah salah satu barang dibuka lalu ditutup.
Tanda kuning tidak mengunci Simpan.

**Kemungkinan dobel.** Bila server mengirim `POSSIBLE_DUPLICATE`: "Struk ini mungkin sudah dicatat."
Tidak mengunci Simpan.

**Dompet** awalnya dompet utama. Peringatan "Waktu ini sebelum saldo awal …" dari form Tambah juga
tampil di sini, karena struk sering lebih tua daripada dompetnya.

**Urutan pesan saat Simpan terkunci:** total, selisih, belum ada barang (minimal satu yang harganya
lebih dari Rp0), kategori yang belum diisi ("3 barang belum punya kategori"), dompet.

**Keluar tanpa menyimpan** (✕ atau tombol kembali): "Buang hasil scan?" dengan "Batal" dan "Buang".

**Setelah disimpan:** "Transaksi disimpan", lalu kembali ke Beranda. Bila simpan gagal, layar tetap
terbuka dengan semua koreksi. Menyimpan ulang memakai ID yang sama, jadi tidak tercatat dua kali.
Simpan menunggu paling lama 30 detik, lalu dianggap tidak ada koneksi. Selama menyimpan, ✕ dan tombol
kembali tidak melakukan apa pun.

### 7.3 Nilai awal bila AI tidak lengkap

| Dari AI | Di layar |
| --- | --- |
| Tanggal kosong | Waktu sekarang, bertanda kuning |
| Total kosong | Kosong, user mengisi |
| Tidak ada barang, total ada | Satu barang: nama toko (atau "Belanja") sebesar total; pajak, service, diskon, dan pembulatan mulai dari 0 supaya angkanya cocok |
| Nama barang atau toko lebih dari 80 huruf | Dipotong ke 80 |
| Tanggal ada, jam tidak tercetak | Jam 00.00 |
| Barang Rp0 (gratis) | Tampil, tidak butuh kategori, tidak ikut disimpan |
| Barang bernilai minus (batal/retur) | Tampil, tidak butuh kategori, ikut mengurangi seperti diskon |
| Keyakinan rendah untuk nomor struk | Diabaikan; nomor struk tidak ditampilkan |

## 8. Server

### 8.1 Edge Function `extract-document`

Mengikuti `PLAN.md` §8, memakai modul yang sudah ada (`extract`, `normalize`, `validate`).

- **Siapa yang boleh memanggil:** `verify_jwt` aktif, dan fungsi memeriksa lagi bahwa pemanggilnya
  user yang login. Akses database memakai sesi user, jadi RLS berlaku. Fungsi **tidak** memakai
  secret key / service role.
- **Masukan:** `{ image_base64, mime_type, doc_type_hint }`. `mime_type` hanya JPEG, PNG, atau WebP.
  Gambar maksimal 4 MB. Aplikasi mengirim hint `receipt`.
- **Urutan:** cek login, cek masukan, cek gate (dompet dan kategori), cek batas harian, panggil AI,
  normalisasi, validasi, simpan ke `extractions`, jawab.
- **Batas harian:** 30 pembacaan yang berhasil per user per hari (WIB). Kuota gratis Groq 100
  permintaan dan 200 ribu token per hari.
- **Batas waktu:** 20 detik per percobaan ke AI, maksimal 1 percobaan ulang, jeda maksimal 10 detik.
  Paket gratis Supabase menghentikan fungsi pada 150 detik. Aplikasi menunggu maksimal 60 detik.
  Batas ini khusus Edge Function; eval tetap memakai batasnya sendiri yang lebih longgar.
- **Cek dobel:** nama toko dan total sama dalam ±5 menit, terhadap transaksi user.
- **Keluaran:** `{ extraction_id, draft, warnings }`.
- **Log:** hanya kode hasil, durasi, dan jumlah token. Tidak pernah isi gambar, isi struk, atau kunci.
- **Model bawaan** diganti menjadi `groq/qwen/qwen3.8-27b:none`; secret `EXTRACT_MODEL` tetap bisa
  menggantinya tanpa ubah kode.

### 8.2 Database (satu migrasi baru)

- `extractions.raw_json` berisi draf yang dikirim ke aplikasi (setelah normalisasi), bukan jawaban mentah
  model.
- Kolom `extractions.final_json jsonb` (boleh kosong): isi layar Periksa saat disimpan. Bentuknya seperti
  ground truth eval (toko, tanggal, total, barang dengan nama dan harga tercetak yang sudah dikoreksi),
  ditambah pajak, service, diskon, pembulatan, dan `accepted_difference` (selisih yang disetujui lewat
  "Pakai total", 0 bila tidak ada).
- Hasil scan yang dibuang tetap berstatus `draft`. Aplikasi tidak mengirim apa pun saat dibuang.
- RPC `save_receipt_transaction(p_id, p_extraction_id, p_wallet_id, p_occurred_at, p_lines,
  p_merchant_or_party, p_note, p_final)` — `security invoker`. Dalam satu transaksi database: catat
  pengeluaran lewat `create_transaction_with_lines` yang sudah ada, isi `source = 'receipt'` dan
  `extraction_id`, lalu tandai extraction `saved` beserta `final_json`. Aman diulang dengan `p_id` yang
  sama. Extraction yang tidak ada atau milik user lain: `P0002`. Ditambahkan setelah peninjauan kode:
  jumlah baris wajib sama dengan `p_final.total` (`DS301`), dan satu struk hanya boleh jadi satu
  transaksi (`23505`).
- Baris transaksi menyimpan nama, kategori, dan jumlah yang sudah termasuk pajak. `qty`,
  `unit_price`, dan `line_kind` selain `item` **tidak** diisi. Karena itu mengubah transaksi hasil scan
  lewat form Ubah tidak membuang apa pun, dan `update_transaction_with_lines` tidak perlu diganti.
- `reference_no` struk tidak disimpan di transaksi. Indeks unik `(user_id, source, reference_no)` akan
  menolak dua toko yang kebetulan memakai nomor struk sama. Nomornya tetap ada di hasil baca AI.

### 8.3 Kode galat dan pesan

| HTTP | Kode | Pesan di aplikasi |
| --- | --- | --- |
| 401 | `UNAUTHORIZED` | Sesi berakhir. Keluar lalu masuk lagi. |
| 403 | `NO_WALLET` | Buat dompet dulu. |
| 403 | `NO_CATEGORY` | Buat kategori pengeluaran dulu. |
| 400 | `BAD_REQUEST` | Foto tidak bisa dibaca. Coba foto lain. |
| 413 | `IMAGE_TOO_LARGE` | Foto terlalu besar. Coba foto ulang. |
| 429 | `DAILY_LIMIT` | Batas 30 scan hari ini sudah habis. Coba besok atau catat manual. |
| 503 | `AI_BUSY` | Pembaca struk sedang sibuk. Coba lagi sebentar. |
| 503 | `AI_QUOTA` | Kuota pembaca struk hari ini habis. Coba besok atau catat manual. |
| 502 | `AI_FAILED` | Struk belum bisa dibaca. Coba lagi atau foto ulang. |
| 500 | `INTERNAL` | Terjadi kesalahan. Coba lagi. |
| — | tidak ada jaringan | Tidak ada koneksi internet. Coba lagi. |
| — | lewat 60 detik | Pembaca struk terlalu lama menjawab. Coba lagi. |

Jawaban berhasil yang tetap tampil sebagai gagal:
- `doc_type` = `unknown`: "Ini tidak terlihat seperti struk. Coba foto lebih dekat dan terang."
- `doc_type` = `bca_transfer` atau `qris_payment`: "Bukti transfer dan QRIS belum didukung. Catat
  manual dulu."

## 9. Aturan pembagian

Masukan: `total` dan harga tercetak setiap barang. Hanya barang dengan harga lebih dari 0 yang
mendapat bagian. Pajak, service, pembulatan, diskon, barang minus, dan selisih yang disetujui tidak
dihitung satu per satu; semuanya sudah tercakup dalam `total − Σ harga`.

1. Bagian tiap barang = `total × harga ÷ Σ harga`, dibulatkan ke bawah.
2. Sisa rupiah dibagikan Rp1 per barang, mulai dari pecahan terbesar. Bila sama, barang yang lebih
   atas didahulukan.
3. Barang dengan bagian Rp0 tidak disimpan.

Hasilnya selalu berjumlah tepat sama dengan `total`. Perkalian memakai `BigInt`, karena dua angka 15
digit melewati batas `int`. Tidak ada `double`.

| Contoh | Barang | Total | Tersimpan |
| --- | --- | --- | --- |
| Pajak 10.000 | 80.000 dan 20.000 | 110.000 | 88.000 dan 22.000 |
| Pajak 10.000, selisih 900 disetujui | 50.000 dan 32.000 | 92.900 | 56.646 dan 36.254 |
| Diskon 10.000 | 60.000 dan 40.000 | 90.000 | 54.000 dan 36.000 |
| Tanpa pajak | 50.000 dan 32.900 | 82.900 | 50.000 dan 32.900 |

## 10. Foto dan privasi

- Aplikasi memperkecil foto (sisi terpanjang 1600 px, JPEG kualitas 80), memperbaiki arah putar, dan
  membuang metadata, termasuk lokasi. Sisi terpendek tidak pernah diperkecil di bawah 800 px, supaya
  huruf pada struk yang panjang dan sempit tetap terbaca.
- Foto hanya ada di memori selama layar Scan terbuka, supaya user bisa mengetuk "Lihat foto struk".
- Salinan sementara dari kamera atau galeri dihapus setelah diperkecil. Yang boleh dihapus **hanya**
  berkas di folder cache aplikasi, tidak pernah berkas di galeri.
- Teks hasil baca AI dan hasil koreksi tersimpan di `extractions`, hanya bisa dibaca pemiliknya.
- `GROQ_API_KEY` dipasang **oleh user sendiri** di Supabase (Edge Functions > Secrets). Disarankan
  membuat kunci baru, karena kunci lama pernah ditempel di percakapan.

## 11. Batasan teknis

- Paket baru: `google_mlkit_document_scanner` 0.7.x (Android saja, masih Beta), `image_picker` 1.2.x,
  `flutter_image_compress` 2.5.x. Kamera, galeri, dan pengecil foto berada di balik satu antarmuka,
  supaya bisa dipalsukan di tes.
- Pertama kali dipakai, pemindai ML Kit mengunduh komponennya lewat Google Play.
- Tampilan mengikuti desain v3. Warna kuning peringatan ditambahkan ke `AppColors` untuk terang dan
  gelap, dengan kontras teks minimal 4,5:1.
- Teks besar sampai 200% tidak boleh memotong angka.
- Izin `INTERNET` ditambahkan ke `AndroidManifest.xml` utama. Sekarang hanya ada di versi debug dan
  profile, jadi versi rilis tidak bisa tersambung.
- `Info.plist` iOS mendapat teks izin kamera dan galeri.
- Model Groq berstatus Preview dan bisa dihentikan mendadak. Penggantinya cukup lewat secret
  `EXTRACT_MODEL` dan kunci API penyedianya.

## 12. Pengujian

- **Deno:** setiap baris §8.3; gate; batas harian; foto dan kunci tidak pernah muncul di log; cek dobel.
- **pgTAP:** `save_receipt_transaction` berhasil, aman diulang, menolak extraction milik user lain,
  mengisi `source` dan `final_json`, dan tidak menyisakan apa pun bila gagal di tengah.
- **Unit Dart:** contoh §9, angka besar, barang Rp0, barang minus, total lebih kecil dari jumlah
  barang; status §7.2; nilai awal §7.3.
- **Widget:** empat keadaan layar Scan; kategori massal; "Pakai total" batal saat selisih berubah;
  Simpan terkunci dengan pesan yang benar; konfirmasi buang; simpan gagal lalu diulang; teks 200%;
  mode gelap.
- **Di emulator:** alur penuh dengan data palsu, ditonton user, seperti di Fase 3.
- Tes yang berubah: `scan_gate_test` (pesan "Segera hadir" hilang).

## 13. Urutan kerja

1. **Bagian 1, server:** migrasi, RPC, Edge Function, dan tesnya. Lalu user memasang `GROQ_API_KEY`,
   dan migrasi serta fungsi dipasang ke cloud setelah user mengizinkan. Belum ada layar yang bisa
   dicoba di akhir bagian ini.
2. **Bagian 2, aplikasi:** layar Scan dan Periksa struk, lalu uji dengan struk asli.

Tes pgTAP butuh Docker. Docker dinyalakan hanya dengan izin user dan dimatikan lagi setelah tes.

## 14. Selesai jika

1. Semua tes lulus.
2. Minimal 10 struk asli (di luar dataset uji) tercatat dengan total yang benar.
3. Akurasi AI **sebelum** dikoreksi dihitung dari `raw_json` dibanding `final_json`, dengan penilaian
   yang sama seperti `tools/eval/metrics.ts`, lalu dicatat di `RESULTS.md`. Struk dengan
   `accepted_difference` bukan 0 diperiksa manual bersama user, karena harga barang yang benar belum
   diketahui. Data struk tidak masuk repo.
4. Hasilnya dibandingkan dengan D7 (total ≥ 98%, F1 barang ≥ 90%). Dengan 10 struk, 98% berarti
   semua total harus terbaca benar. Bila kurang, user memutuskan: ganti model atau tambah contoh.

## 15. Keputusan pembuat (boleh dikoreksi user)

- Tidak ada pilihan jenis dokumen di layar Scan sampai Fase 5, karena baru struk yang didukung.
- Foto bisa dilihat lagi selama memeriksa.
- Tidak ada barang yang terpilih di awal; bar kategori langsung menawarkan "semua barang".
- Toleransi Rp100 dari `PLAN.md` tetap dipakai untuk "Cocok dengan struk".
- Cek dobel hanya memperingatkan.
- Pembacaan yang gagal tidak mengurangi batas 30 per hari.
- Siapa pun yang bisa login ke aplikasi bisa memakai kuota Groq ini (maksimal 30 per hari per akun).
  Diterima, karena aplikasi dipakai sendiri dan APK tidak dibagikan.
- Jam di struk dibaca sebagai WIB.

Diserahkan ke pembuat: nama kelas dan berkas, animasi, ikon, serta bentuk persis lembar "Ubah barang".
