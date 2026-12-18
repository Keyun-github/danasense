# Evaluasi akurasi Gemini (Fase 2)

Mengukur seberapa akurat Gemini membaca struk, bukti transfer BCA, dan bukti QRIS sebelum UI scan
dibuat. Kode ekstraksinya (`schema.ts`, `prompt.ts`, `normalize.ts`, `validate.ts`, `gemini.ts`) ada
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
| `items`             | Struk saja: `[{ "name": "...", "amount": 12000 }]` dengan `amount` = subtotal baris (setelah dikali qty, sebelum diskon total). Baris modifier digabung ke item di atasnya. Transfer & QRIS: `[]` |
| `verified`          | `false` untuk draf; ubah ke `true` setelah dicek terhadap gambar                                                                                                                                  |
| `notes`             | Opsional, catatan bebas                                                                                                                                                                           |

Alur yang disepakati: Claude membuat draf `<id>.json` dengan `verified: false`, lalu kamu memeriksa
setiap file terhadap gambarnya, memperbaiki yang salah, dan mengubah `verified` jadi `true`. Eval
hanya memakai file `verified: true`, kecuali dijalankan dengan `--include-unverified`.

## 3. Jalankan

Butuh [Deno](https://deno.com) 2.x dan API key Gemini **tier berbayar** (data tier gratis dipakai
Google untuk melatih model). Key hanya di environment shell, tidak ditulis ke file:

```bash
read -s GEMINI_API_KEY && export GEMINI_API_KEY
deno task eval
deno task eval -- --models gemini-helium:minimal,gemini-helium:low,gemini-3.5-flash-lite:minimal
deno task eval -- --models gemini-4-neon:low --only receipt
deno task eval -- --help
```

Setiap run menulis `tools/eval/out/<waktu>/summary.md` (ringkasan) dan `results.json` (draf per
dokumen; berisi data pribadi, sudah di-`.gitignore`). Request dikirim dengan `store: false`, jadi
Gemini tidak menyimpan gambarnya.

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
| Biaya/scan      | Perkiraan dari token × harga per 1 juta token di `report.ts` (token thinking dihitung sebagai output)                                                                      |

Panggilan API yang gagal dihitung salah untuk semua field. Jalankan ulang eval setiap kali
`prompt.ts`, `schema.ts`, atau model berubah.

## Tes

```bash
deno task test    # dari root repo; tidak memanggil Gemini
```
