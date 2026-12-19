# Test plan Fase 2: model AI gratis (Gemini + Groq) dan eval yang bisa dilanjutkan

Disusun 19 Desember 2026 untuk commit `dfb5350` sampai `745c538` di branch `development`.

## 1. Yang berubah

| Commit                          | Perubahan                                                                                                           | File utama                                       |
| ------------------------------- | ------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------ |
| `dfb5350`                       | Kode ekstraksi + skrip eval pertama; prompt `2026-12-19.2` (aturan PPN sudah termasuk harga, `unit_price` modifier) | `prompt.ts`, `normalize.ts`, `validate.ts`       |
| `cbf9b20`                       | Bagian bersama dipisah: spec model, jenis error, retry, deteksi kuota harian                                        | `provider.ts`, `gemini.ts`                       |
| `800f8d4`                       | Provider kedua: Groq Qwen 3.8 27B dengan skema JSON `strict`                                                        | `groq.ts`, `extract.ts`, `schema.ts`             |
| `deea709`                       | Format model `[provider/]model[:level]`; laporan menampilkan ⏳ jika belum lengkap                                  | `report.ts`                                      |
| `878b6e3`                       | Cache per dokumen, lanjut setelah kuota habis, kandidat tanpa key dilewati                                          | `cache.ts`, `run_eval.ts`                        |
| `76ce5f7`                       | Panggilan gagal tidak dinilai; kunci cache mencakup seluruh request                                                 | `cache.ts`, `report.ts`, `run_eval.ts`           |
| `e6db549`, `3e5903f`, `745c538` | Dokumen dan keputusan (tier gratis, temperature Qwen `0`)                                                           | `CLAUDE.md`, `PLAN.md`, `docs/superpowers/specs` |

**Tidak berubah:** `app/` (Flutter) dan `supabase/migrations/`. Tampilan aplikasi tetap sama, jadi
tidak ada yang perlu dites di emulator.

**Belum bisa dites:** Edge Function dan secret `EXTRACT_MODEL` (baru dibuat di Fase 4).

## 2. Kondisi awal (dijalankan 19 Desember 2026)

| Pemeriksaan                                        | Hasil                                                               |
| -------------------------------------------------- | ------------------------------------------------------------------- |
| `deno task test`                                   | 82 lolos, 0 gagal                                                   |
| `deno task check`, `deno lint`, `deno fmt --check` | Bersih                                                              |
| `flutter analyze`, `flutter test`                  | Bersih, 11 lolos                                                    |
| pgTAP (`supabase test db`)                         | Tidak dijalankan: Supabase CLI belum terpasang; skema tidak berubah |
| Panggilan sungguhan ke Groq                        | **Belum pernah**                                                    |
| Eval dengan prompt `.2`                            | **Belum pernah selesai** (folder cache belum ada)                   |

Semua tes otomatis memakai jawaban palsu. Risiko terbesar ada di panggilan sungguhan (bagian 5).

## 3. Persiapan

1. Buat key Groq gratis di <https://console.groq.com> → **API Keys**. Key Gemini yang lama tetap
   dipakai.
2. Buka satu terminal di folder `danasense`, lalu tempel kedua key (tidak tampil di layar):

   ```bash
   read -s "GEMINI_API_KEY?Key Gemini: " && echo && export GEMINI_API_KEY
   ```

   ```bash
   read -s "GROQ_API_KEY?Key Groq: " && echo && export GROQ_API_KEY
   ```

3. Pakai terminal yang sama untuk semua tes di bawah. Setelah selesai:
   `unset GEMINI_API_KEY GROQ_API_KEY`.

Dataset saat ini: 22 dokumen (19 sintetis `verified: true`, 3 foto Wikimedia `verified: false`).
Jangan masukkan struk asli sebelum semua tes di bagian 5 lolos.

## 4. Tes tanpa kuota

Status ✅ = sudah dijalankan dan sesuai.

| ID | Langkah                                                         | Hasil yang diharapkan                           | Status |
| -- | --------------------------------------------------------------- | ----------------------------------------------- | ------ |
| A1 | `deno task test`                                                | 82 lolos, 0 gagal                               | ✅     |
| A2 | `deno task eval -- --help`                                      | Cara pakai tampil, exit 0                       | ✅     |
| A3 | `deno task eval` tanpa key sama sekali                          | Dua baris "Dilewati", exit 2                    | ✅     |
| A4 | `deno task eval -- --models groq/qwen/qwen3.8-27b:minimal`      | Ditolak: level tidak dikenal untuk groq, exit 2 | ✅     |
| A5 | `--limit 0` dan `--salah`                                       | Ditolak dengan pesan jelas, exit 2              | ✅     |
| A6 | `git check-ignore` untuk `tools/eval/out/cache/` dan `dataset/` | Keduanya diabaikan git                          | ✅     |
| A7 | Cari pola key (`gsk_…`, `AIza…`) di seluruh riwayat git         | Tidak ada                                       | ✅     |

## 5. Tes dengan API sungguhan

Jalankan berurutan. Kalau satu gagal, berhenti dan perbaiki dulu supaya kuota tidak terbuang.

| ID  | Perintah / langkah                                                                                          | Hasil yang diharapkan                                                                                                                       |
| --- | ----------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| B1  | `deno task eval -- --models groq/qwen/qwen3.8-27b:none --only receipt --limit 1`                            | Groq menerima request; `syn-r01-minimart` selesai, kolom Error 0, D7 ⏳ karena `--limit 1`                                                  |
| B2  | `deno task eval -- --models gemini-3.5-flash-lite:minimal --only receipt --limit 1`                         | Sama, untuk Gemini                                                                                                                          |
| B3  | Ulangi B1                                                                                                   | Baris dokumen bertanda `(cache)`, selesai seketika, skor sama                                                                               |
| B4  | B1 dengan `--limit 3`                                                                                       | Dokumen pertama `(cache)`, hanya 2 panggilan baru                                                                                           |
| B5  | Jalankan B1 dengan `--limit 6`, tekan Ctrl-C setelah 4 dokumen, lalu jalankan lagi                          | Dokumen yang sudah selesai `(cache)`, sisanya dilanjutkan                                                                                   |
| B6  | `GROQ_API_KEY=salah deno task eval -- --models groq/qwen/qwen3.8-27b:none --only receipt --limit 1 --fresh` | ⏳, "1 dokumen gagal dipanggil", error HTTP 401; B3 setelahnya masih memakai cache                                                          |
| B7  | `env -u GROQ_API_KEY deno task eval -- --limit 1`                                                           | Groq "Dilewati", Gemini tetap jalan                                                                                                         |
| B8  | Eval lengkap: `deno task eval -- --include-unverified`                                                      | Kedua model selesai 22 dokumen; D7 ⏳ karena 3 belum diverifikasi. Groq sekitar 11 menit karena batas 8K token/menit; 429 ditunggu otomatis |
| B8b | `deno task eval` (setelah B8)                                                                               | 19 dokumen terverifikasi, semua `(cache)`, kolom D7 ✅ atau ❌                                                                              |
| B9  | Ubah `total` di satu file ground truth, ulangi B8, lalu kembalikan                                          | Semua `(cache)`; skor total turun satu dokumen                                                                                              |
| B10 | Cek key tidak bocor (perintah di bawah)                                                                     | `aman` dua kali                                                                                                                             |
| B11 | Kuota harian habis (kalau terjadi saat B8)                                                                  | Model itu berhenti, model lain lanjut, ⏳, saran jalankan besok. Besoknya hanya sisa dokumen yang dipanggil                                 |

Perintah B10:

```bash
for k in "${GEMINI_API_KEY:?}" "${GROQ_API_KEY:?}"; do grep -rqF -- "$k" tools/eval/out && echo BOCOR || echo aman; done
```

## 6. Tes akurasi dan aturan prompt

Dinilai dari hasil B8. Perintah ini menampilkan pajak dan peringatan per struk dari run terakhir:

```bash
jq -r '.documents | to_entries[] | .key as $m | .value[] | select(.doc_type=="receipt") | [$m, .id, .draft.tax, .score.total, (.warnings|join(","))] | @tsv' "$(ls -td tools/eval/out/2*/ | head -1)results.json"
```

| ID | Dokumen                                                               | Hasil yang diharapkan                                                                                      |
| -- | --------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| C1 | `syn-r01-minimart`, `syn-r07-supermarket-panjang`, `wiki-lawson-qris` | `tax` = 0 dan tidak ada `TOTAL_MISMATCH` (di run pertama PPN-nya ikut dijumlahkan)                         |
| C2 | `syn-r02-resto`, `syn-r03-kafe`, `syn-r08-sate`, `syn-r09-resto-foto` | **Regresi:** pajak di atas subtotal tetap terbaca: 12800, 16300, 15400, 10000                              |
| C3 | `syn-r03-kafe` (modifier)                                             | Tidak ada `ITEM_MISMATCH`                                                                                  |
| C4 | `syn-r07-supermarket-panjang`                                         | 33 item terbaca; jawaban Groq tidak terpotong                                                              |
| C5 | `syn-r10-tunai-besar`                                                 | Total = belanja, bukan uang tunai (di run pertama dokumen ini timeout)                                     |
| C6 | 5 transfer BCA + 4 QRIS                                               | Total benar semua; biaya admin tidak ikut total                                                            |
| C7 | `wiki-bca-edc`, `wiki-lawson-qris`                                    | `DATE_SUSPICIOUS` wajar (struk lebih dari 1 tahun). Slip EDC juga wajar kena `TOTAL_MISMATCH` (tanpa item) |
| C8 | 19 dokumen terverifikasi (B8b)                                        | Bandingkan dengan D7: total ≥ 98%, F1 item ≥ 90%                                                           |

Dengan 19 dokumen, satu salah baca saja sudah menurunkan total ke 94,7%. Jadi hasil C8 hanya
gambaran awal. Keputusan D7 tetap butuh dataset asli (±50 struk, ±20 BCA, ±10 QRIS).

## 7. Celah yang ditemukan saat menyusun plan ini

G1 sampai G6 ditemukan dari kode dan simulasi tanpa jaringan, G7 sampai G11 dari eval Groq. Per 19
Desember 2026, G1, G2, G6, dan G9 sudah diperbaiki, sisanya belum.

| ID  | Celah                                                                                                                                                                  | Dampak                                                                                            | Usulan                                                                        |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| G1  | Run dengan `--limit 1` atau `--include-unverified` tetap bisa menampilkan D7 ✅                                                                                        | **Sedang.** Hasil sebagian terlihat lolos, bertentangan dengan anti-goal di spec                  | **Diperbaiki:** D7 ⏳ dan laporan menulis alasannya                           |
| G2  | `unit_price` = `amount / qty` dibulatkan. Contoh qty 7, amount 10000: `ITEM_MISMATCH` palsu karena toleransi hanya Rp1                                                 | **Sedang.** Peringatan palsu di aplikasi nanti                                                    | **Diperbaiki:** toleransi Rp1 per unit qty, minimal Rp1                       |
| G3  | Nama provider salah ketik (`grok/…`) diam-diam dianggap model Gemini                                                                                                   | Rendah. Semua dokumen gagal dengan error yang membingungkan                                       | Tolak awalan yang tidak dikenal                                               |
| G4  | HTTP 400 dari Groq karena jawaban tidak sesuai skema dianggap "belum dinilai", dan isi errornya masuk laporan                                                          | Rendah. Dokumen bisa ⏳ selamanya. Dokumentasi Groq menyatakan ini tidak terjadi di mode `strict` | Pantau di B1 dan B8; perbaiki jika muncul                                     |
| G5  | `tools/eval/README.md` bagian 4 masih menulis panggilan gagal "dihitung salah untuk semua field", padahal sekarang tidak dinilai                                       | Rendah. Dokumen saling bertentangan                                                               | Hapus kalimat itu                                                             |
| G6  | `tools/eval/RESULTS.md` masih menulis "Belum dijalankan: dataset uji belum tersedia"                                                                                   | Rendah                                                                                            | Perbarui setelah B8                                                           |
| G7  | Tanggal karangan model tidak dinilai salah jika ground truth `null` (contoh `wiki-taxi-yogya`: tahun 1901)                                                             | Rendah. `DATE_SUSPICIOUS` menangkap contoh ini                                                    | Hitung salah jika ground truth `null` tapi model mengisi nilai                |
| G8  | Latensi di laporan ikut menghitung waktu tunggu rate limit (26 detik, padahal panggilannya ±2 detik)                                                                   | Rendah. Angka latensi menyesatkan                                                                 | Ukur hanya percobaan yang berhasil                                            |
| G9  | Diskon per item dihitung dua kali oleh Qwen (`syn-r01-minimart`): prompt tidak menyebut `amount` harus sebelum diskon                                                  | **Sedang.** `TOTAL_MISMATCH` memblokir simpan sampai dikoreksi                                    | **Diperbaiki:** aturan diskon di prompt `.3` dan skema                        |
| G10 | Dengan prompt `.3`, satu angka di struk panjang salah baca: SHAMPO 32000, bukan 32900 (`syn-r07-supermarket-panjang`). Prompt `.2` membacanya benar                    | Rendah. `TOTAL_MISMATCH` menangkapnya                                                             | Nilai lagi dengan struk asli; jangan setel prompt untuk satu gambar           |
| G11 | Tier gratis Groq juga membatasi 1.000 token output/menit. Struk 33 item menghasilkan ±1.550 token, dan sebagian permintaan ditolak dengan HTTP 429 "Request too large" | **Sedang.** Scan bisa gagal walau kuota harian masih ada                                          | Run eval diulang dan lanjut dari cache; putuskan penanganannya sebelum Fase 4 |

## 8. Hasil 19 Desember 2026 (Groq, prompt `.2` lalu `.3`)

| Tes                              | Hasil                                                                                                                                  |
| -------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| B1, B3, B4, B6, B8, B8b, B9, B10 | Lolos                                                                                                                                  |
| B5                               | Lolos, dengan jawaban API palsu: berhenti setelah 6 dokumen, lalu 6 dari cache, 2 baru                                                 |
| B2, B7                           | Belum: butuh key Gemini                                                                                                                |
| B11                              | Tidak terjadi: kuota harian tidak habis                                                                                                |
| C1                               | `tax` = 0 di ketiganya. `TOTAL_MISMATCH` di `syn-r01-minimart` (G9) hilang di `.3`, tapi muncul di `syn-r07-supermarket-panjang` (G10) |
| C2 sampai C7                     | Sesuai                                                                                                                                 |
| C8                               | ✅ total 100% (19/19), F1 item 98,6%, sama di `.2` dan `.3`                                                                            |

## 9. Kriteria selesai

- [x] Bagian 4 lolos semua.
- [ ] B1 sampai B10 (termasuk B8b) lolos (B11 hanya jika kuota habis).
- [ ] C1 sampai C7 sesuai untuk minimal satu model.
- [x] G1 dan G2 diperbaiki dengan tes.
- [x] Hasil B8 dicatat di `tools/eval/RESULTS.md`.

Lolos plan ini berarti kodenya siap dipakai untuk dataset asli. Fase 2 sendiri baru selesai setelah
D7 tercapai pada dataset asli dan model terpilih dicatat.
