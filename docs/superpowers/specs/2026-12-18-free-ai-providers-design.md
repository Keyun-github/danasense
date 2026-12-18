# Desain: model AI gratis untuk ekstraksi dokumen (Gemini Flash-Lite + Groq Qwen)

Tanggal: 2026-12-18 · Status: disetujui user (2026-12-18) · Ukuran: perubahan kecil-menengah
(kode ekstraksi bersama + skrip eval + dokumen; belum ada Edge Function)

## Kenapa

Eval Fase 2 kena kuota harian Gemini tier gratis (kelas Flash ±20 permintaan/hari, 5/menit), padahal
satu run eval mengirim ±80 dokumen per model. User hanya bisa memakai layanan AI gratis. Tujuannya:
eval (dan nanti scan di aplikasi) jalan dengan model gratis yang akurasinya mendekati Gemini, dan
pilihan model dibuktikan dengan angka terhadap target D7 (total ≥ 98%, F1 item ≥ 90%).

## Tujuan

- Eval membandingkan Gemini Flash-Lite (gratis) dan Groq Qwen 3.8 27B (gratis) pada dataset yang
  sama.
- Eval tahan kuota harian: hasil per dokumen disimpan, run berikutnya melanjutkan, bukan mengulang.
- Kode ekstraksi bersama siap dipakai Edge Function Fase 4, dengan provider dipilih lewat secret
  tanpa ubah kode.

## Bukan tujuan

- Edge Function `extract-document` itu sendiri (tetap Fase 4).
- Failover otomatis antar provider saat runtime.
- Provider lain (OpenRouter, Mistral, model lokal).
- Mengubah isi prompt atau skema (`PROMPT_VERSION` tetap).

## Anti-goal

- API key masuk ke file, repo, log, atau cache.
- Hasil eval yang belum lengkap tampil seolah lolos (atau gagal) D7.

## Pendekatan

| | Pendekatan | Untung | Rugi |
| --- | --- | --- | --- |
| A | Gemini saja: default Flash-Lite + eval bisa dilanjutkan | Paling kecil; akurasi paling dekat Gemini | Data tier gratis dipakai Google; tidak ada pembanding/cadangan |
| **B** | **A + Groq/Qwen sebagai provider kedua** | Angka nyata untuk memilih; cadangan saat kuota satu provider habis; opsi yang tidak melatih model dengan data | Lebih banyak kode; perlu key Groq |
| C | Pindah total ke Groq | Privasi lebih baik | Belum ada bukti lolos D7 |

**Dipilih user: B.**

## Keputusan yang berubah

- PLAN.md §2 "Pembaca dokumen: Gemini" → Gemini **atau** Groq, dipilih lewat eval.
- PLAN.md §4 "Gunakan tier berbayar" → tier gratis dipakai. Risikonya dicatat: data tier gratis
  Gemini dipakai Google untuk meningkatkan produk. Groq menyatakan tidak melatih model dengan data
  API dan tidak menyimpannya secara default.
- Secret produksi `GEMINI_MODEL` → `EXTRACT_MODEL` (format sama dengan eval), ditambah
  `GROQ_API_KEY`. Keduanya hanya di Supabase secrets; untuk eval lokal hanya env var sementara di
  shell, sama seperti `GEMINI_API_KEY` sekarang.

## Desain

### Cara menulis model

`[provider/]model[:level]`. Tanpa prefix berarti Gemini, jadi perintah lama tetap jalan.

- `gemini-3.5-flash-lite:minimal`
- `groq/qwen/qwen3.8-27b:none`: `none` = mode instruct (tanpa thinking);
  `low` / `medium` / `high` / `default` = mode thinking.

Level divalidasi per provider (Gemini: `minimal`…`xhigh`; Groq: `none`, `low`, `medium`, `high`,
`default`).

### Kode bersama (`supabase/functions/extract-document/`)

- `provider.ts` (baru): tipe bersama (`TokenUsage`, `ExtractResponse`), `ExtractError` (menggantikan
  `GeminiError`), `retryAfterMs`, loop retry, `parseModelSpec`.
- `gemini.ts`: perilaku tetap, memakai `provider.ts`.
- `groq.ts` (baru): `POST https://api.groq.com/openai/v1/chat/completions`, key di header
  `Authorization: Bearer`.
  - Pesan: system = `SYSTEM_INSTRUCTION`; user = teks hint + gambar sebagai
    `data:<mime>;base64,...`.
  - `response_format` = `json_schema` dengan `strict: true`, memakai skema yang sama ditambah
    `additionalProperties: false` di setiap objek (syarat mode strict Groq). Skema yang dikirim ke
    Gemini tidak diubah.
  - `temperature: 0`, `seed: 0`, `reasoning_effort` dari level, `reasoning_format: "hidden"` saat
    thinking aktif.
  - Token dibaca dari `usage` (input, output, reasoning).
- `extract.ts` (baru): `extractDocument(spec, …)` memilih provider dari spec. Ini yang dipakai eval
  dan nanti Edge Function.
- Kuota harian habis menjadi error khusus (`quotaExhausted`): 429 yang meminta tunggu > 90 detik,
  atau pesan kuota per hari. Error ini tidak di-retry.

### Eval (`tools/eval/`)

- Default `--models`: `gemini-3.5-flash-lite:minimal,groq/qwen/qwen3.8-27b:none`. Flash
  (`gemini-helium`) tetap bisa dipakai lewat `--models`.
- **Cache per dokumen** di `tools/eval/out/cache/` (folder `out/` sudah di-`.gitignore`).
  - Kunci = hash gambar + provider + model + level + hint + teks prompt + skema. Kalau prompt,
    skema, atau gambar berubah, dokumen itu otomatis dipanggil ulang.
  - Isi: output mentah model, token, latensi. Tanpa gambar, tanpa key.
  - Yang disimpan: jawaban sukses, dan jawaban rusak dari model (mis. JSON tidak valid) supaya skor
    tidak berubah-ubah. Error jaringan/kuota tidak disimpan, jadi dicoba lagi di run berikutnya.
  - `--fresh` mengabaikan cache.
- Saat kuota satu kandidat habis: kandidat itu berhenti, kandidat lain lanjut. Laporan menulis
  "X dari Y dokumen selesai, jalankan perintah yang sama besok untuk melanjutkan", dan kolom D7
  menampilkan ⏳ (bukan ✅/❌) sampai semua dokumen selesai. Metrik dihitung dari dokumen yang selesai.
- Kandidat yang key-nya tidak ada di env dilewati dengan peringatan; eval gagal hanya jika tidak ada
  kandidat yang bisa jalan.
- Concurrency default per provider: Gemini 3, Groq 1 (kuota Groq gratis 8K token/menit ≈ 2
  dokumen/menit; 200K token/hari ≈ 40–50 dokumen/hari). `--concurrency` tetap bisa menimpa.
- Harga Groq Qwen ($0,80 / $4,00 per 1 juta token) ditambahkan untuk perkiraan biaya jika suatu saat
  berbayar; tier gratis tetap $0.
- `deno.json` task `eval`: `--allow-env=GEMINI_API_KEY,GROQ_API_KEY`,
  `--allow-net=generativelanguage.googleapis.com,api.groq.com`.

### Dokumen yang diperbarui

- `CLAUDE.md`: keputusan baru di tabel; aturan rahasia mencakup `GROQ_API_KEY`.
- `PLAN.md` §2, §4, §8, §12: disesuaikan, dengan catatan tanggal perubahan.
- `README.md`, `tools/eval/README.md` (cara membuat key Groq gratis, cara melanjutkan eval),
  `tools/eval/RESULTS.md` (tabel kandidat).

## Tes

Tanpa jaringan (fetch dipalsukan):

- Body request Groq, parsing jawaban dan token, retry 429/5xx, deteksi kuota habis (Gemini dan
  Groq).
- `parseModelSpec` (dengan/tanpa prefix, level tidak valid).
- Skema strict: semua objek tertutup, semua field `required`; skema Gemini tetap sama.
- Cache: hit, miss, `--fresh`, kunci berubah saat prompt berubah.
- Laporan menampilkan ⏳ saat belum lengkap.

Semua tes lama tetap lulus (`deno task test`, `deno task check`).

## Risiko

- Panggilan sungguhan ke Groq dan Gemini tidak bisa dicoba dari lingkungan pengembangan ini (tidak
  ada key, host Groq diblokir di sini). Run pertama dilakukan user. Kalau API menolak bentuk
  request, perbaikan dilakukan dari pesan error-nya.
- Angka kuota gratis Gemini Flash-Lite (±500/hari) dari sumber pihak ketiga. Angka pasti ada di
  halaman rate-limit AI Studio proyek user.
- `qwen/qwen3.8-27b` berstatus Preview di Groq, jadi bisa berubah atau dihapus.

## Diserahkan ke pembuat

Nama fungsi internal, format file cache, dan teks pesan CLI.

## Git

Commit di branch sesi `claude/zen-bohr-lcm299`. `CLAUDE.md` meminta commit langsung ke
`development`, dan saat ini kedua branch menunjuk commit yang sama. Setelah semua tes lulus, hasilnya
juga di-push ke `development` jika user setuju.
