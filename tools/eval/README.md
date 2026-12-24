# Evaluasi akurasi model AI (Fase 2)

Mengukur seberapa akurat model AI gratis membaca struk, bukti transfer BCA, dan bukti QRIS sebelum
UI scan dibuat. Kandidat default: **Gemini Flash-Lite** (`gemini-3.5-flash-lite`) dan **Groq Qwen
3.8 27B** (`groq/qwen/qwen3.8-27b`), keduanya tier gratis. Kode ekstraksinya (`schema.ts`,
`prompt.ts`, `normalize.ts`, `validate.ts`, `provider.ts`, `gemini.ts`, `groq.ts`, `extract.ts`) ada
di `supabase/functions/extract-document/` dan dipakai bersama oleh Edge Function (Fase 4) dan skrip
ini.

Target (D7): **total benar ≥ 98%** dokumen dan **F1 item ≥ 90%**. Hasil yang dipilih dicatat di
[RESULTS.md](RESULTS.md).

## 1. Siapkan dataset

Taruh gambar di `tools/eval/dataset/` (sudah di-`.gitignore`, **jangan di-commit**: berisi data
pribadi). Target jumlah: ±50 struk, ±20 bukti BCA (m-BCA, myBCA, KlikBCA), ±10 bukti QRIS.

Nama file bebas, tanpa spasi, mis. `struk-001.jpg`, `bca-mbca-003.png`, `qris-002.jpg`.

Kecilkan foto kamera supaya mirip yang nanti dikirim aplikasi (sisi terpanjang 1600 px, JPEG
kualitas 80). Screenshot tidak perlu dikecilkan.

```bash
cd tools/eval/dataset && sips -Z 1600 -s format jpeg -s formatOptions 80 struk-*.jpg
```

## 2. Ground truth

Setiap gambar `<id>.<ext>` butuh `<id>.json` berisi jawaban yang benar. Contoh:
[example.ground_truth.json](example.ground_truth.json).

| Field               | Isi                                                                                                                                                                                               |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `doc_type`          | `receipt` \| `bca_transfer` \| `qris_payment`                                                                                                                                                     |
| `merchant_or_party` | Nama toko / merchant, atau nama penerima untuk transfer. `null` jika tidak ada                                                                                                                    |
| `occurred_at`       | `YYYY-MM-DDTHH:MM` waktu tercetak (WIB), atau `YYYY-MM-DD` jika jam tidak ada                                                                                                                     |
| `total`             | Bilangan bulat rupiah yang dibayar. Transfer: nominal tanpa biaya admin                                                                                                                           |
| `reference_no`      | Nomor referensi / transaksi persis seperti tercetak, atau `null`                                                                                                                                  |
| `admin_fee`         | Transfer saja: biaya admin dalam rupiah, `0` jika tertulis gratis atau tidak ada. Hapus barisnya kalau tidak tahu                                                                                 |
| `items`             | Struk saja: `[{ "name": "...", "amount": 12000 }]` dengan `amount` = subtotal baris (setelah dikali qty, sebelum diskon total). Baris modifier digabung ke item di atasnya. Transfer & QRIS: `[]` |
| `verified`          | `false` untuk draf; ubah ke `true` setelah dicek terhadap gambar                                                                                                                                  |
| `notes`             | Opsional, catatan bebas                                                                                                                                                                           |

Alur yang disepakati: Claude membuat draf `<id>.json` dengan `verified: false`, lalu kamu memeriksa
setiap file terhadap gambarnya, memperbaiki yang salah, dan mengubah `verified` jadi `true`. Eval
hanya memakai file `verified: true`, kecuali dijalankan dengan `--include-unverified`.

## 3. Jalankan

Butuh [Deno](https://deno.com) 2.x dan minimal satu API key gratis:

- **Gemini**: buat key di [Google AI Studio](https://aistudio.google.com/apikey).
- **Groq**: daftar di [console.groq.com](https://console.groq.com), lalu menu **API Keys** → buat
  key.

Key hanya di environment shell, tidak ditulis ke file. Kandidat yang key-nya tidak di-set dilewati
(dengan pesan), kandidat lain tetap jalan.

```bash
read -s GEMINI_API_KEY && export GEMINI_API_KEY
read -s GROQ_API_KEY && export GROQ_API_KEY
deno task eval                                  # Flash-Lite vs Qwen
deno task eval -- --models groq/qwen/qwen3.8-27b:none,groq/qwen/qwen3.8-27b:low
deno task eval -- --models gemini-helium:minimal --only receipt
deno task eval -- --help
```

Format model: `[provider/]model[:level]`. Tanpa awalan berarti Gemini.

| Model                           | Level                                                       |
| ------------------------------- | ----------------------------------------------------------- |
| `gemini-3.5-flash-lite:minimal` | `minimal`, `low`, `medium`, `high`, `xhigh`                 |
| `groq/qwen/qwen3.8-27b:none`    | `none` (tanpa thinking), `low`, `medium`, `high`, `default` |

### Kuota gratis dan melanjutkan eval

| Model                          | Kuota gratis (per Desember 2026)                                                                                          |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------- |
| Gemini Flash-Lite              | ±500 permintaan/hari (sumber pihak ketiga; angka pasti di [rate limit AI Studio](https://aistudio.google.com/rate-limit)) |
| Gemini Flash (`gemini-helium`) | ±20 permintaan/hari, 5/menit                                                                                              |
| Groq Qwen 3.8 27B              | 100 permintaan/hari, 8K token/menit, 200K token/hari → ±40–50 dokumen/hari                                                |

Jawaban model untuk setiap dokumen disimpan di `tools/eval/out/cache/` (tanpa gambar, tanpa key).
Kalau kuota harian sebuah model habis, model itu berhenti, model lain tetap jalan, dan laporan
menulis "X dari Y dokumen selesai" dengan kolom D7 ⏳. **Jalankan perintah yang sama besoknya**:
dokumen yang sudah selesai diambil dari cache, hanya sisanya yang dipanggil. Kuota Gemini direset
tengah malam waktu Pasifik (sekitar pukul 15.00 WIB).

Kolom D7 juga tetap ⏳ kalau run-nya hanya sebagian: ada dokumen yang tidak ikut karena `--limit`
atau `--only`, atau ada ground truth yang belum diverifikasi (`--include-unverified`). Laporan
menuliskan alasannya.

Cache otomatis tidak dipakai kalau gambar, model, level, hint, atau isi request (prompt, skema,
parameter) berubah. Kalau ground truth kamu koreksi, cukup jalankan ulang: skor dihitung ulang tanpa
memanggil API. Pakai `--fresh` untuk memaksa semua dokumen dipanggil ulang; kalau run `--fresh`
terhenti karena kuota, lanjutkan besok **tanpa** `--fresh`.

Jawaban rusak dari model (mis. JSON tidak valid atau terpotong) ikut disimpan dan dihitung salah.
Panggilan yang tidak mendapat jawaban (error jaringan atau HTTP, setelah dicoba ulang) tidak
disimpan dan belum dinilai: kolom D7 tetap ⏳, laporan menampilkan error pertamanya, dan run
berikutnya mencoba dokumen itu lagi.

Setiap run menulis `tools/eval/out/<waktu>/summary.md` (ringkasan) dan `results.json` (draf per
dokumen). Keduanya berisi data pribadi dan sudah di-`.gitignore`.

**Privasi:** data yang dikirim ke tier gratis Gemini dipakai Google untuk meningkatkan produknya
(request tetap dikirim dengan `store: false`). Groq menyatakan tidak menyimpan data inferensi secara
default dan tidak melatih model dengan data API.

## 4. Metrik

| Metrik          | Cara hitung                                                                                                                                                                |
| --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Total           | `total` draf sama persis dengan ground truth                                                                                                                               |
| F1 item         | Item cocok jika `amount` sama persis dan kemiripan nama ≥ 0,8 (Levenshtein, huruf kecil, tanpa tanda baca); pasangan satu-satu. Dihitung gabungan (micro) dari semua struk |
| Lolos cek total | Struk yang tidak kena `TOTAL_MISMATCH` (Σ item − diskon + pajak + service + pembulatan = total, toleransi Rp100)                                                           |
| Jenis dok       | `doc_type` tebakan model sama dengan ground truth (dengan `--hint auto`)                                                                                                   |
| Tanggal         | Menit yang sama (atau hari yang sama jika ground truth tanpa jam)                                                                                                          |
| Merchant        | Sama, salah satu memuat yang lain, atau kemiripan ≥ 0,8                                                                                                                    |
| No. ref         | Sama persis                                                                                                                                                                |
| Biaya/scan      | Perkiraan **jika berbayar**, dari token × harga per 1 juta token di `report.ts` (token thinking dihitung sebagai output). Di tier gratis biayanya Rp0                      |

Panggilan API yang gagal dihitung salah untuk semua field. Jalankan ulang eval setiap kali
`prompt.ts`, `schema.ts`, atau model berubah.

## 5. Akurasi dari pemakaian nyata

Setiap struk yang disimpan lewat aplikasi menyimpan hasil baca AI (`extractions.raw_json`) dan hasil
setelah kamu koreksi (`extractions.final_json`). Keduanya dibandingkan dengan metrik yang sama:

1. Ekspor `id, raw_json, warnings, final_json` dari baris `status = 'saved'` dan
   `doc_type = 'receipt'` ke `tools/eval/out/scans.json` (sebuah daftar JSON). Isinya data pribadi;
   folder `out/` sudah di-`.gitignore`.
2. Jalankan `deno task score-scans`.
3. Hapus filenya setelah angkanya dicatat.

Struk yang disimpan dengan "Pakai total" tetap dinilai totalnya. Barangnya tidak dinilai, karena
harga yang benar belum diketahui: ID-nya ditampilkan supaya diperiksa manual.

## Tes

```bash
deno task test    # dari root repo; tidak memanggil API apa pun
```
