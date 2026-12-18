# danasense
DanaSense is an AI-powered personal finance management app built with Flutter and Supabase. It simplifies financial tracking through intelligent receipt scanning, BCA transfer and QRIS recognition powered by Google Gemini, alongside multi-wallet management, expense tracking, budgeting, and financial analytics.

## Struktur repo

| Folder | Isi |
| --- | --- |
| `PLAN.md` | Spesifikasi lengkap dan roadmap per fase |
| `CLAUDE.md` | Aturan kerja + keputusan yang sudah diambil |
| `app/` | Aplikasi Flutter (Android dulu, iOS menyusul) |
| `supabase/` | Migrasi Postgres, RLS, tes database (pgTAP), dan kode ekstraksi dokumen (`functions/extract-document/`) |
| `tools/eval/` | Evaluasi akurasi Gemini ([panduan](tools/eval/README.md)) |
| `docs/` | Panduan setup, mis. [Google Sign-In](docs/SETUP-GOOGLE-SIGN-IN.md) |

## Status

- Fase 1 (fondasi): login Google + skema database dengan RLS.
- Fase 2 (evaluasi Gemini): kode ekstraksi + skrip eval selesai; menunggu dataset uji.
