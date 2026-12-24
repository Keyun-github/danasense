# danasense
DanaSense is an AI-powered personal finance management app built with Flutter and Supabase. It simplifies financial tracking through intelligent receipt scanning, BCA transfer and QRIS recognition powered by free-tier AI models (Google Gemini or Groq), alongside multi-wallet management, expense tracking, budgeting, and financial analytics.

## Struktur repo

| Folder | Isi |
| --- | --- |
| `PLAN.md` | Spesifikasi lengkap dan roadmap per fase |
| `CLAUDE.md` | Aturan kerja + keputusan yang sudah diambil |
| `app/` | Aplikasi Flutter (Android dulu, iOS menyusul) |
| `supabase/` | Migrasi Postgres, RLS, tes database (pgTAP), dan kode ekstraksi dokumen (`functions/extract-document/`) |
| `tools/eval/` | Evaluasi akurasi model AI ([panduan](tools/eval/README.md)) |
| `tools/release/` | Pembuat kunci rilis Android |
| `docs/` | Panduan: [Google Sign-In](docs/SETUP-GOOGLE-SIGN-IN.md), [rilis Android](docs/RILIS-ANDROID.md) |

## Status

- Fase 1 (fondasi): login Google + skema database dengan RLS.
- Fase 2 (evaluasi model AI): kode ekstraksi (Gemini + Groq, tier gratis) + skrip eval yang bisa dilanjutkan saat kuota harian habis; menunggu hasil eval pada dataset uji.
