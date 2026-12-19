# Hasil evaluasi model AI

Target D7: total benar ≥ 98% dokumen, F1 item ≥ 90%.

## Status

Baru uji awal dengan dataset kecil. **Belum menentukan D7 atau model terpilih**: dataset asli (±50
struk, ±20 BCA, ±10 QRIS) belum tersedia (lihat [README.md](README.md)).

### Uji awal 19 Desember 2026

Hint `auto`, 19 dokumen sintetis terverifikasi (10 struk, 5 transfer BCA, 4 QRIS).

| Model                           | Prompt         | Total         | F1 item | Lolos cek total | Tanggal, merchant, no. ref | Token in/out |
| ------------------------------- | -------------- | ------------- | ------- | --------------- | -------------------------- | ------------ |
| `groq/qwen/qwen3.8-27b:none`    | `2026-12-19.3` | 100% (19/19)  | 98,6%   | 90% (9/10)      | 100%                       | 2056 / 373   |
| `groq/qwen/qwen3.8-27b:none`    | `2026-12-19.2` | 100% (19/19)  | 98,6%   | 90% (9/10)      | 100%                       | 1962 / 367   |
| `gemini-3.5-flash-lite:minimal` | –              | Belum diulang | –       | –               | –                          | –            |

- Dengan 3 foto asli dari Wikimedia (ground truth belum diverifikasi), total Groq benar 22/22 di
  kedua versi prompt.
- Prompt `.3` memperbaiki `syn-r01-minimart`: di `.2`, diskon per item dipotong dari harga item dan
  juga dicatat di `discount`, sehingga kena `TOTAL_MISMATCH`.
- Angka ringkasan tidak naik karena muncul satu salah baca baru: `syn-r07-supermarket-panjang` (33
  item, foto miring), SHAMPO terbaca 32000, bukan 32900. Saat diulang, hasilnya konsisten: 32000 di
  3 dari 3 percobaan dengan `.3`, 32900 di 2 dari 2 percobaan dengan `.2`. Ini salah baca angka,
  bukan salah aturan, dan `TOTAL_MISMATCH` menangkapnya. Prompt tidak disetel khusus untuk satu
  gambar ini.
- Foto tulisan tangan tanpa tanggal yang jelas diisi tahun 1901, bukan `null`. `DATE_SUSPICIOUS`
  menangkapnya.
- Satu panggilan Groq ±2 detik. Angka latensi di laporan (±26 detik) ikut menghitung waktu tunggu
  batas 8K token/menit.

## Kandidat model

Per 18 Desember 2026. Semua dijalankan di tier gratis; harga berbayar hanya pembanding (per 1 juta
token, input / output).

| Model                   | Spec eval                       | Kuota gratis                                         | Harga berbayar | Catatan                                                 |
| ----------------------- | ------------------------------- | ---------------------------------------------------- | -------------- | ------------------------------------------------------- |
| Gemini Flash-Lite       | `gemini-3.5-flash-lite:minimal` | ±500 permintaan/hari (sumber pihak ketiga)           | $0,30 / $2,50  | Kandidat default; disebut cocok untuk ekstraksi JSON    |
| Groq Qwen 3.8 27B       | `groq/qwen/qwen3.8-27b:none`    | 100 permintaan/hari, 8K token/menit, 200K token/hari | $0,80 / $4,00  | Kandidat default; model terbuka, status Preview di Groq |
| Gemini Flash            | `gemini-helium:minimal`         | ±20 permintaan/hari                                  | $1,50 / $7,50  | Butuh ±4 hari untuk ±80 dokumen; pakai cache            |
| Gemini Pro (bila perlu) | `gemini-4-neon:low`             | Tidak tersedia gratis                                | $3,00 / $15,00 | Hanya jika berbayar                                     |

## Model terpilih

Belum ada. Diisi setelah eval: model + level (spec untuk `EXTRACT_MODEL`), versi prompt, angka per
metrik, token rata-rata per scan, dan apakah kuota gratisnya cukup untuk pemakaian harian.
