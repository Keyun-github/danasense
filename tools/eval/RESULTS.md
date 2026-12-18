# Hasil evaluasi Gemini

Target D7: total benar ≥ 98% dokumen, F1 item ≥ 90%.

## Status

Belum dijalankan: dataset uji belum tersedia (lihat [README.md](README.md)).

## Kandidat model

Dari dokumentasi Gemini per 19 Desember 2026 (harga per 1 juta token, input / output):

| Kelas di PLAN.md | Model                   | Harga          | Catatan                                                  |
| ---------------- | ----------------------- | -------------- | -------------------------------------------------------- |
| Flash            | `gemini-helium`         | $1,50 / $7,50  | Pengganti yang direkomendasikan untuk `gemini-3.6-flash` |
| Flash-Lite       | `gemini-3.5-flash-lite` | $0,30 / $2,50  | Disebut cocok untuk ekstraksi JSON terstruktur           |
| Pro (bila perlu) | `gemini-4-neon`         | $3,00 / $15,00 | Pengganti `gemini-3.1-pro-preview`                       |

## Model terpilih

Belum ada. Diisi setelah eval: model, `thinking_level`, versi prompt, angka per metrik, token dan
biaya rata-rata per scan.
