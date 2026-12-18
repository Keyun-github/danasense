# Hasil evaluasi model AI

Target D7: total benar ≥ 98% dokumen, F1 item ≥ 90%.

## Status

Belum dijalankan: dataset uji belum tersedia (lihat [README.md](README.md)).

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
