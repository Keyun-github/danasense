# PLAN.md — Aplikasi Pencatatan Keuangan Pribadi (Scan Struk, Bukti Transfer BCA, QRIS)

> Dokumen ini adalah spesifikasi untuk Claude Code. Baca seluruhnya sebelum menulis kode.
> Kerjakan **per fase secara berurutan** (lihat "Roadmap"). Jangan lompat fase.
> Untuk setiap item di bagian **"Keputusan terbuka"**, **TANYAKAN ke user dulu** sebelum mengimplementasikan bagian yang terkait. Jangan mengambil keputusan sendiri.

---

## 1. Ringkasan

Aplikasi mobile pribadi (hanya untuk 1 pengguna: pemilik) untuk mencatat keuangan:

1. Foto **struk belanja** (makanan/minuman, minimarket, restoran) → dibaca AI → daftar item.
2. Foto/screenshot **bukti transfer BCA** (m-BCA, myBCA, KlikBCA) → dibaca AI.
3. Screenshot **bukti bayar QRIS** → dibaca AI.
4. User **memilih kategori untuk setiap item** (satu struk bisa dipecah ke beberapa kategori), lalu menyimpan.
5. User **wajib membuat minimal 1 kategori pengeluaran** sebelum fitur scan bisa dipakai.

Prinsip utama: **AI hanya mengisi draf.** Tidak ada transaksi tersimpan sebelum user memeriksa angka dan memilih kategori.

## 2. Keputusan yang sudah final

| Aspek | Keputusan |
| --- | --- |
| Pengguna | Pribadi, 1 orang |
| Platform | Flutter. Rilis **Android dulu**; iOS menyusul (belum ada akun Apple Developer). Kode harus tetap kompatibel iOS. |
| Pembaca dokumen | Cloud AI **gratis**: Gemini Flash-Lite atau Groq Qwen 3.8 27B, dipilih lewat eval Fase 2; dipanggil **hanya** dari Supabase Edge Function (diubah 2026-12-18; sebelumnya Gemini kelas Flash) |
| Backend | **Supabase**: Auth, Postgres + RLS, Edge Functions |
| Penyimpanan | Cloud dengan login akun, sinkron antar perangkat |
| Detail struk | **Per item**; satu struk bisa dipecah ke beberapa kategori (split) |
| Sumber bukti v1 | Bukti transfer **BCA** (m-BCA, myBCA, KlikBCA) + bukti bayar **QRIS** |
| Fitur v1 | Pemasukan, **multi dompet**, **budget per kategori**, **laporan grafik** |
| Kategori | Template ditawarkan saat setup (user tetap memilih sendiri), mendukung **sub-kategori** (maks. 2 level). **Tidak ada** saran kategori otomatis. |
| Transfer ke rekening/e-wallet milik sendiri | Dicatat sebagai **pindah dana** (bukan pengeluaran) |
| Foto asli | **Tidak disimpan**. Gambar dibuang setelah dibaca; hanya hasil JSON yang disimpan. |

## 3. Keputusan terbuka — WAJIB TANYA USER

Jangan implementasikan bagian terkait sebelum user menjawab. Kolom "Saran" hanya rekomendasi.

| No | Pertanyaan | Pilihan | Saran | Mempengaruhi |
| --- | --- | --- | --- | --- |
| D1 | Pajak, service charge, diskon pada struk yang di-split | (a) dibagi proporsional ke item; (b) jadi baris sendiri dengan kategori pilihan user | **Dijawab 2026-12-23: (a)** | Fase 4 – layar periksa |
| D2 | Kategori biaya admin transfer | (a) user pilih tiap kali; (b) kategori tetap di pengaturan | **Dijawab 2026-12-23: (b)** | Fase 5 |
| D3 | Gate scan juga wajib minimal 1 dompet? | Ya / Tidak | Ya | Fase 3 – onboarding |
| D4 | Metode login | Email+password / Google Sign-In / keduanya | Google Sign-In | Fase 1 |
| D5 | Isi template kategori | Daftar dari user | Minta user kirim daftar | Fase 3 |
| D6 | Nomor rekening penerima | Simpan lengkap / samarkan (4 digit terakhir) | **Dijawab 2026-12-23: samarkan** | Fase 5 |
| D7 | Target akurasi sebelum lanjut ke UI scan | Total ≥ 98%, item ≥ 90%, atau lain | Pakai angka ini | Fase 2 |
| D8 | Bukti transfer yang **diterima** dari orang lain | Dibaca sebagai pemasukan / manual saja | **Dijawab 2026-12-23: manual saja** | Fase 5 |

Sebelum Fase 2, minta user menyediakan: ±50 foto struk asli, ±20 bukti BCA (ketiga format, **termasuk contoh myBCA** karena formatnya belum terverifikasi), ±10 bukti QRIS.

---

## 4. Tech stack

**Aplikasi (Flutter, Dart 3, null-safety)**

- `supabase_flutter` — auth, database, memanggil Edge Function
- `flutter_riverpod` — state management (gunakan Riverpod generator bila cocok)
- `go_router` — navigasi + redirect guard (login, gate kategori)
- `google_mlkit_document_scanner` — kamera dengan auto-crop (Android); fallback `image_picker` untuk iOS & galeri
- `image_picker` — pilih dari galeri
- `flutter_image_compress` — kompres gambar sebelum upload
- Menu Bagikan (Android) — penghubung kecil buatan sendiri di `MainActivity.kt`, bukan paket `receive_sharing_intent`: foto langsung ke memori, tanpa salinan dan tanpa log (diubah 2026-12-23)
- Grafik laporan digambar dengan kotak biasa dari Flutter, tanpa `fl_chart`: hanya ada batang mendatar dan enam batang tegak (diubah 2026-12-24)
- `intl` — format Rupiah (`id_ID`) dan tanggal
- `freezed` + `json_serializable` — model data
- Test: `flutter_test`, `mocktail`

**Server (Supabase)**

- Postgres dengan migrasi di `supabase/migrations/`
- RLS di **semua** tabel
- Edge Function TypeScript/Deno: `supabase/functions/extract-document/`
- Secrets: `GEMINI_API_KEY`, `GROQ_API_KEY`, `EXTRACT_MODEL` (format `[provider/]model[:level]`, default `groq/qwen/qwen3.8-27b:none` mulai Fase 4, harus bisa diganti tanpa ubah kode). (diubah 2026-12-18, sebelumnya `GEMINI_MODEL`; default diubah 2026-12-23, sebelumnya `gemini-3.5-flash-lite:minimal`)

**AI**

- Gemini API (REST Interactions API) dengan structured output (`response_format` + JSON schema). **Cek dokumentasi Gemini terbaru** untuk nama field schema dan nama model yang berlaku saat implementasi.
- Groq API (chat completions, OpenAI-compatible) dengan `response_format: json_schema` mode `strict` untuk `qwen/qwen3.8-27b`. **Cek dokumentasi Groq terbaru.**
- Pakai **tier gratis** (diubah 2026-12-18; sebelumnya tier berbayar). Konsekuensi: data tier gratis Gemini dipakai Google untuk meningkatkan produk; Groq menyatakan tidak menyimpan data inferensi secara default dan tidak melatih model dengan data API.

## 5. Struktur proyek

```
finance_app/
├── PLAN.md
├── CLAUDE.md                      # ringkasan aturan kerja (buat di Fase 1)
├── app/                           # proyek Flutter
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/                   # router, theme, bootstrap
│   │   ├── core/                  # money (Rupiah), date utils, errors, supabase client
│   │   └── features/
│   │       ├── auth/
│   │       ├── onboarding/        # dompet pertama + kategori (gate)
│   │       ├── wallets/
│   │       ├── categories/
│   │       ├── transactions/      # list, detail, form manual, split lines
│   │       ├── scan/              # capture, upload, review screen
│   │       ├── budgets/
│   │       └── reports/
│   └── test/
├── supabase/
│   ├── migrations/
│   ├── functions/
│   │   └── extract-document/
│   │       ├── index.ts
│   │       ├── prompt.ts
│   │       ├── schema.ts
│   │       ├── normalize.ts
│   │       └── validate.ts
│   └── tests/                     # tes RLS (SQL / pgTAP)
└── tools/
    └── eval/                      # skrip evaluasi akurasi model AI (Deno)
        ├── dataset/               # gambar uji + ground truth JSON (JANGAN di-commit ke repo publik)
        └── run_eval.ts
```

## 6. Model data (Postgres)

Aturan umum:

- Uang disimpan sebagai **`bigint` rupiah** (tanpa desimal). Jangan pakai `double` di Dart untuk uang; gunakan `int`.
- Semua tabel punya `user_id uuid not null default auth.uid() references auth.users`.
- RLS: `user_id = auth.uid()` untuk select/insert/update/delete.
- Kategori disimpan di **baris** (`transaction_lines`), bukan di transaksi, agar struk bisa di-split.

```sql
-- Enums
create type wallet_kind as enum ('bank', 'ewallet', 'cash', 'other');
create type category_type as enum ('expense', 'income');
create type transaction_type as enum ('expense', 'income', 'transfer');
create type transaction_source as enum ('manual', 'receipt', 'bca_transfer', 'qris');
create type line_kind as enum ('item', 'tax', 'service', 'discount', 'admin_fee', 'rounding', 'other');

create table wallets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  name text not null,
  kind wallet_kind not null,
  opening_balance bigint not null default 0,
  archived boolean not null default false,
  created_at timestamptz not null default now()
);

create table categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  parent_id uuid references categories(id),
  name text not null,
  type category_type not null,
  icon text,
  color text,
  sort_order int not null default 0,
  archived boolean not null default false,
  created_at timestamptz not null default now()
);
-- Constraint (trigger): parent harus milik user yang sama, bertipe sama, dan parent itu sendiri tidak punya parent (maks. 2 level).

create table extractions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  doc_type text not null,            -- receipt | bca_transfer | qris_payment | unknown
  model text not null,
  raw_json jsonb not null,
  warnings jsonb not null default '[]',
  status text not null default 'draft', -- draft | saved | discarded
  created_at timestamptz not null default now()
);

create table transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  type transaction_type not null,
  wallet_id uuid not null references wallets(id),
  to_wallet_id uuid references wallets(id),          -- hanya untuk type = 'transfer'
  occurred_at timestamptz not null,
  total_amount bigint not null check (total_amount >= 0),
  merchant_or_party text,
  note text,
  source transaction_source not null default 'manual',
  reference_no text,
  extraction_id uuid references extractions(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((type = 'transfer') = (to_wallet_id is not null)),
  check (to_wallet_id is null or to_wallet_id <> wallet_id)
);
create unique index transactions_ref_unique
  on transactions (user_id, source, reference_no)
  where reference_no is not null;

create table transaction_lines (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  transaction_id uuid not null references transactions(id) on delete cascade,
  category_id uuid not null references categories(id),
  description text,
  qty numeric(10,3),
  unit_price bigint,
  amount bigint not null,            -- boleh negatif hanya untuk line_kind = 'discount' (tergantung jawaban D1)
  line_kind line_kind not null default 'item',
  sort_order int not null default 0
);

create table budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  category_id uuid not null references categories(id),
  month date not null,               -- selalu tanggal 1 bulan tsb
  amount bigint not null check (amount > 0),
  unique (user_id, category_id, month)
);
```

Aturan integritas (implementasikan sebagai trigger/constraint, plus validasi di aplikasi):

1. Transaksi `expense`/`income`: jumlah `transaction_lines.amount` = `total_amount` (cek dengan **deferred constraint trigger** agar header + baris bisa diinsert dalam satu transaksi DB). Simpan header + baris lewat **satu RPC** (`create_transaction_with_lines`) supaya atomik.
2. Transaksi `transfer` (pindah dana) **tidak punya** baris. Biaya admin = transaksi `expense` terpisah yang ditautkan (tambahkan kolom `related_transaction_id` bila perlu).
3. Kategori baris harus bertipe sama dengan tipe transaksi (expense ↔ expense).
4. Kategori yang sudah dipakai tidak bisa dihapus, hanya diarsipkan. **Kategori pengeluaran aktif terakhir tidak bisa diarsipkan/dihapus.**
5. Fungsi `has_active_expense_category()` (security invoker) dipakai oleh aplikasi dan Edge Function untuk gate.

Views untuk laporan (security invoker):

- `v_wallet_balances` — saldo per dompet = opening_balance + pemasukan − pengeluaran ± pindah dana.
- `v_monthly_expense_by_category` dan `v_budget_progress` tidak dibuat; diganti satu fungsi, lihat Aturan Fase 6 (diubah 2026-12-24).

### Aturan Fase 3 (ditambahkan 2026-12-19)

Diterapkan di `supabase/migrations/20261219122653_phase3_manual_recording.sql`; tes di `supabase/tests/database/`.

**Dompet** — kolom baru:

- `is_primary boolean not null default false`: maksimal satu dompet utama per user (partial unique index). Dompet aktif pertama otomatis jadi utama. Dompet utama tidak bisa diarsipkan/dihapus oleh user (pindahkan dulu lewat `set_primary_wallet`), dan dompet terarsip tidak bisa jadi utama. Selama user punya dompet, harus ada satu dompet utama: constraint trigger deferred menolak (`DS103`) commit yang membiarkan user punya dompet tanpa utama, misalnya mengosongkan `is_primary` langsung atau menyimpan dompet pertama yang terarsip.
- `opening_balance_at timestamptz not null default now()`: tanggal saldo awal. Hanya transaksi dengan `occurred_at >= opening_balance_at` yang memengaruhi saldo dompet itu.
- Dompet terarsip tidak bisa jadi sumber/tujuan transaksi baru (atau dipilih baru saat edit).

**Kategori:**

- Kategori pengeluaran aktif terakhir tidak bisa diarsipkan, dihapus, atau diganti tipenya.
- Mengarsipkan induk ikut mengarsipkan semua sub-kategorinya (cascade).
- Sub-kategori aktif tidak boleh berada di bawah induk terarsip.
- Kategori yang sudah dipakai baris transaksi tidak bisa ganti tipe; kategori terarsip tidak bisa dipilih untuk baris baru (baris lama yang sudah memakainya tetap boleh).

**Transaksi:**

- `expense`/`income` wajib punya baris, dan jumlah `amount` baris = `total_amount` (deferred constraint trigger). Tipe kategori tiap baris = tipe transaksi.
- `transfer` tidak punya baris dan `total_amount` > 0. Baris manual juga harus > 0.
- `type` transaksi tidak bisa diubah setelah dibuat.

**Fungsi dan view** (semua security invoker, RLS berlaku sebagai pemanggil):

- `create_transaction_with_lines(p_type, p_wallet_id, p_occurred_at, p_lines jsonb, p_to_wallet_id, p_amount, p_merchant_or_party, p_note, p_id) returns uuid` — insert header + baris secara atomik. `p_lines` adalah array JSON `{category_id, amount, description?}`; untuk `transfer`, jumlah diambil dari `p_amount`. `p_id` (opsional) adalah ID dari aplikasi: memanggil ulang dengan ID yang sama memperbarui transaksi itu, bukan mencatat yang kedua (`20261220051234_idempotent_create_transaction.sql`).
- `update_transaction_with_lines(p_id, p_wallet_id, p_occurred_at, p_lines, p_to_wallet_id, p_amount, p_merchant_or_party, p_note) returns void` — mengganti header dan seluruh baris secara atomik; tipe tidak berubah.
- `v_wallet_balances` — saldo per dompet (`balance` bigint) = `opening_balance` + efek transaksi sejak `opening_balance_at`; transfer dihitung per sisi. Dompet terarsip tetap muncul.
- `expense_total_between(p_from, p_to) returns bigint` — total `expense` pada rentang `[p_from, p_to)`, 0 jika kosong.
- `has_active_wallet() returns boolean` — gate scan (keputusan D3).
- `set_primary_wallet(p_wallet_id) returns void` — memindahkan dompet utama secara atomik.
- Schema `private` berisi helper RPC (`parse_manual_lines`, `check_manual_shape`); tidak diekspos lewat API.

**Kode error** (SQLSTATE; pesan Inggris dari database, aplikasi menerjemahkannya ke Bahasa Indonesia):

| Kode | Terjadi saat |
| --- | --- |
| `DS101` | Dompet terarsip jadi sumber/tujuan transaksi baru, atau baru dipilih saat edit |
| `DS102` | User mengarsipkan/menghapus dompet utama, atau dompet terarsip dijadikan utama |
| `DS103` | Dompet user akan tersisa tanpa dompet utama (dicek saat commit); ganti dompet utama hanya lewat `set_primary_wallet` |
| `DS201` | Kategori pengeluaran aktif terakhir akan berhenti jadi kategori pengeluaran aktif (arsip, hapus, ganti tipe) |
| `DS202` | Kategori terarsip dipilih untuk baris yang belum memakainya |
| `DS203` | Tipe kategori baris berbeda dari tipe transaksi, atau kategori yang sudah dipakai berganti tipe |
| `DS204` | Sub-kategori aktif berada di bawah induk terarsip |
| `DS301` | Expense/income tanpa baris, atau jumlah `amount` baris <> `total_amount` (deferred) |
| `DS302` | Transfer punya baris |
| `DS303` | Jumlah baris manual atau jumlah transfer <= 0 |
| `DS304` | Update, atau create ulang dengan `p_id` yang sama, mengubah `type` transaksi |
| `22023` | Argumen RPC salah bentuk (field hilang, transfer tanpa tujuan, `p_lines` bukan array) |
| `P0002` | Transaksi/dompet target RPC tidak ada untuk pemanggil |

### Aturan Fase 4 (ditambahkan 2026-12-23)

Diterapkan di `supabase/migrations/20261223071937_receipt_scan.sql`.

- `extractions.raw_json` berisi draf yang dikirim ke aplikasi (setelah normalisasi). Kolom baru `extractions.final_json jsonb` berisi isi layar Periksa saat disimpan (harga tercetak yang sudah dikoreksi, pajak, diskon, `accepted_difference`). Perbandingan keduanya menghasilkan akurasi AI (`deno task score-scans`).
- `save_receipt_transaction(p_id, p_extraction_id, p_wallet_id, p_occurred_at, p_lines, p_merchant_or_party, p_note, p_final) returns uuid` — mencatat pengeluaran (`source = 'receipt'`) dan menandai extraction `saved`, keduanya atau tidak sama sekali. Memanggil ulang dengan `p_id` yang sama memperbarui transaksi itu. Extraction yang tidak ada atau milik user lain: `P0002`. Jumlah baris yang tidak sama dengan `p_final.total` (yang dibayar user): `DS301`. Satu struk hanya satu transaksi: struk yang sudah dicatat dengan ID lain, atau `p_id` milik transaksi lain, ditolak dengan `23505`.
- Baris struk hanya menyimpan nama, kategori, dan jumlah yang sudah termasuk pajak/diskon; `qty` dan `unit_price` tetap kosong. `reference_no` struk tidak disimpan di transaksi, karena dua toko bisa memakai nomor yang sama.

### Aturan Fase 5 (ditambahkan 2026-12-24)

Diterapkan di `supabase/migrations/20261223090205_transfer_proofs.sql`; tes di `supabase/tests/database/proof_rpc.test.sql`.

- Kolom baru `transactions.related_transaction_id`: hanya terisi pada biaya admin dan menunjuk ke transfernya. Menghapus transfer ikut menghapus biaya adminnya.
- Tabel baru `user_settings` (satu baris per user, RLS): `admin_fee_category_id` berisi kategori tetap untuk biaya admin (D2). Pilihan terakhir user menjadi kategori tetap yang baru.
- `save_proof_transaction(p_id, p_extraction_id, p_type, p_wallet_id, p_to_wallet_id, p_category_id, p_occurred_at, p_amount, p_merchant_or_party, p_note, p_reference_no, p_fee_amount, p_fee_category_id, p_final) returns uuid` — mencatat bukti BCA atau QRIS (`source = 'bca_transfer'` atau `'qris'`), biaya adminnya sebagai pengeluaran terpisah, dan kategori tetapnya, lalu menandai extraction `saved`: semuanya atau tidak sama sekali. `p_amount` tidak termasuk biaya admin. Memanggil ulang dengan `p_id` yang sama mengganti seluruh catatan sebelumnya, juga bila jenisnya berubah atau biayanya dihapus.
- Penolakan: `P0002` bila extraction tidak ada untuk pemanggil; `22023` bila argumen salah bentuk, jenisnya pemasukan (D8), atau QRIS dicatat sebagai pindah dana atau dengan biaya admin; `23505` bila nomor referensi sudah dipakai transaksi lain, bukti sudah dicatat dengan ID lain, atau `p_id` milik transaksi lain.
- Nomor rekening penerima disimpan sebagai `••••` dan 4 digit terakhir (D6). Bukti yang dibaca sebelum Fase 5 ikut disamarkan oleh migrasi ini.

### Aturan Fase 6 (ditambahkan 2026-12-24)

Diterapkan di `supabase/migrations/20261224032244_budgets_and_reports.sql`; tes di `supabase/tests/database/reports.test.sql`.

- `expense_by_category(p_bounds timestamptz[]) returns table (period int, category_id uuid, amount bigint)` — jumlah pengeluaran per kategori untuk setiap rentang di antara dua batas yang berurutan. Batas bulan dikirim aplikasi, supaya sama dengan Riwayat. Sub-kategori belum dijumlahkan ke induknya; itu dilakukan aplikasi.
- Budget hanya untuk kategori pengeluaran induk, diisi tiap bulan. Penolakan: `DS501` bila kategorinya bukan pengeluaran induk; `DS502` bila kategorinya diarsipkan dan bulan itu belum punya budget. Budget yang sudah ada tetap bisa diubah.
- Beranda mengambil total bulan ini dari fungsi yang sama dengan Laporan. `expense_total_between` tidak dipakai lagi oleh aplikasi baru, tetapi tetap ada untuk aplikasi versi lama.

## 7. Alur pengguna

### A. Onboarding + gate kategori

1. Daftar/masuk (metode: lihat D4).
2. Buat dompet pertama (nama, jenis, saldo awal).
3. Layar kategori: tampilkan template (lihat D5) sebagai pilihan **yang belum dicentang**. User mencentang template dan/atau membuat kategori sendiri, termasuk sub-kategori.
4. Tombol "Lanjut" aktif hanya jika ada **≥ 1 kategori pengeluaran**.
5. Gate di router: jika belum ada kategori pengeluaran aktif (dan dompet, tergantung D3), tombol Scan menampilkan ajakan "Buat kategori dulu" yang membuka layar kategori.
6. Gate kedua di server: Edge Function menolak dengan error `NO_CATEGORY` jika user tidak punya kategori pengeluaran aktif.

### B. Scan struk (split per item)

1. Ambil foto (document scanner dengan auto-crop) atau pilih dari galeri.
2. Kompres: sisi terpanjang ±1600 px, tetapi sisi pendek minimal 800 px supaya struk panjang tetap terbaca (2026-12-23); JPEG kualitas ±80.
3. Kirim ke Edge Function `extract-document` (base64 atau multipart) dengan `doc_type_hint` = `auto | receipt | bca_transfer | qris_payment`.
4. Terima draf + peringatan.
5. **Layar periksa**: semua field bisa diedit; field dengan confidence < 0,8 disorot kuning; total yang tidak cocok disorot merah dan memblokir tombol Simpan sampai user memperbaiki angkanya atau memilih "Pakai total ini" (selisih dibagi ke tiap item). (diubah 2026-12-23)
6. Penetapan kategori: multi-select item → "Set kategori"; juga "Semua item ke kategori X". Setiap item **wajib** punya kategori.
7. Pajak/service/diskon dibagi proporsional ke tiap item saat disimpan; jumlah baris tepat sama dengan total (D1, 2026-12-23).
8. Pilih dompet sumber → Simpan (RPC atomik).

### C. Bukti transfer BCA

1. Dari galeri atau menu Bagikan.
2. AI mengekstrak: tanggal, jam, nominal, biaya, rekening & nama penerima, bank tujuan, berita, nomor referensi, status, format (`m-BCA | myBCA | KlikBCA`).
3. Status bukan "Berhasil"/"Sukses" → peringatan; simpan hanya dengan konfirmasi.
4. `reference_no` dan nominal sudah ada → tampilkan "Bukti ini sudah tercatat" dan cegah duplikat. Aturan lengkap di Bagian 8.
5. User memilih:
   - **Pengeluaran**: pilih satu kategori di layar "Periksa bukti"; bisa dipecah ke beberapa baris lewat "Ubah transaksi" di Riwayat (2026-12-23).
   - **Pindah dana**: pilih dompet tujuan milik sendiri → transaksi `transfer`.
6. Biaya admin → transaksi pengeluaran terpisah (kategori sesuai D2).

Field yang diketahui dari format KlikBCA: Tanggal, Jam, Nomor Referensi, Nomor Rekening, Nama Penerima, Kota, Bank, Cabang, Jumlah, Biaya, Berita, Layanan Transfer (LLG/RTGS/dll.), Jenis Transfer, Nomor Urut, Status.
Field yang diketahui dari m-BCA: "m-Transfer: Berhasil", tanggal transaksi, rekening tujuan, nama penerima, total transfer, nomor transaksi.
Format myBCA: **belum terverifikasi** — gunakan contoh dari user.

### D. Bukti bayar QRIS

1. Screenshot dari aplikasi bank/e-wallet.
2. AI mengekstrak: nama merchant, nominal, tanggal, jam, nomor referensi, aplikasi pembayar.
3. Selalu `expense`; user pilih kategori + dompet → Simpan.

### E. Manual

Pemasukan, pengeluaran (dengan split), dan pindah dana bisa dicatat tanpa foto, memakai komponen layar periksa yang sama.

## 8. Edge Function `extract-document`

**Request**

```json
{ "image_base64": "...", "mime_type": "image/jpeg", "doc_type_hint": "auto" }
```

Header `Authorization: Bearer <access token user>`.

**Langkah**

1. Verifikasi JWT; ambil `user_id`.
2. Cek `has_active_wallet()` dan `has_active_expense_category()`; jika false → `403 { "code": "NO_WALLET" }` atau `NO_CATEGORY`. (diubah 2026-12-23)
3. Batas 30 pembacaan berhasil per user per hari (WIB), dihitung dari tabel `extractions` → `429 DAILY_LIMIT`. (diubah 2026-12-23)
4. Panggil model sesuai `EXTRACT_MODEL` (Gemini atau Groq): gambar + prompt + JSON schema, `temperature: 0`. (diubah 2026-12-18)
5. Normalisasi (`normalize.ts`):
   - Angka format Indonesia: `"25.000"` → 25000, `"25.000,00"` → 25000, `"Rp 1.250.000"` → 1250000.
   - Tanggal → ISO 8601, zona waktu `Asia/Jakarta` bila tidak ada zona.
   - Nomor rekening penerima disamarkan (`mask.ts`) menjadi `••••` dan 4 digit terakhir, juga di nama dan berita, sebelum disimpan atau dikirim ke aplikasi. (ditambahkan 2026-12-24)
6. Validasi (`validate.ts`) → daftar `warnings`.
7. Simpan ke `extractions` (raw_json + warnings, **tanpa gambar**).
8. Kembalikan `{ extraction_id, draft, warnings }`.
9. Jangan pernah me-log isi gambar atau base64. Log hanya berisi kode hasil, durasi, jumlah token, dan kode penyebab. (diubah 2026-12-23)

**Batas dan kode galat** (ditambahkan 2026-12-23): gambar JPEG/PNG/WebP maksimal 4 MB; AI diberi 20 detik per percobaan, 1 percobaan ulang, jeda maksimal 10 detik; aplikasi menunggu maksimal 60 detik. Galat dijawab `{ "code": "..." }`:

| HTTP | Kode |
| --- | --- |
| 400 | `BAD_REQUEST` |
| 401 | `UNAUTHORIZED` |
| 403 | `NO_WALLET`, `NO_CATEGORY` |
| 413 | `IMAGE_TOO_LARGE` |
| 429 | `DAILY_LIMIT` |
| 500 | `INTERNAL` |
| 502 | `AI_FAILED` |
| 503 | `AI_BUSY`, `AI_QUOTA` |

**Skema keluaran model (target)**

```json
{
  "doc_type": "receipt | bca_transfer | qris_payment | unknown",
  "merchant_or_party": "string | null",
  "occurred_at": "2026-12-18T17:38:00+07:00",
  "currency": "IDR",
  "items": [
    { "name": "string", "qty": 1, "unit_price": 25000, "amount": 25000 }
  ],
  "discount": 0,
  "tax": 0,
  "service_charge": 0,
  "rounding": 0,
  "admin_fee": 0,
  "total": 25000,
  "reference_no": "string | null",
  "payment_app": "string | null",
  "transfer": {
    "bca_format": "m-BCA | myBCA | KlikBCA | null",
    "to_account": "string | null",
    "to_name": "string | null",
    "to_bank": "string | null",
    "note": "string | null",
    "transfer_service": "string | null",
    "status": "string | null"
  },
  "field_confidence": { "total": 0.98, "items": 0.85, "occurred_at": 0.9, "reference_no": 0.95 }
}
```

**Aturan prompt (`prompt.ts`)**

- Semua nominal ditulis sebagai bilangan bulat rupiah.
- Jangan menebak nilai yang tidak terbaca → `null`.
- Satu baris struk = satu item; baris modifier (mis. "+ extra shot", "Less sugar") digabung ke item di atasnya.
- Kenali label Indonesia: PPN, PB1, Pajak Resto, Service, Svc, Disc/Diskon, Pembulatan, Biaya Admin, Total, Grand Total, Tunai, Kembali.
- Harga item (`amount`, `unit_price`) ditulis sebelum diskon; potongan hanya masuk ke `discount` dan dihitung sekali (ditambahkan 2026-12-19).
- Jangan masukkan "Tunai", "Kembali", "Bayar" sebagai item.
- BCA: salin nomor referensi/nomor transaksi persis, termasuk huruf dan tanda hubung.
- Gambar bukan dokumen yang didukung → `doc_type: "unknown"`.

**Validasi otomatis**

| Cek | Aturan | Jika gagal |
| --- | --- | --- |
| Total struk | Σ item − diskon + pajak + service + pembulatan = total (toleransi Rp100) | `TOTAL_MISMATCH` (blokir simpan sampai diperbaiki, atau user memilih "Pakai total ini"; diubah 2026-12-23) |
| Item | qty × unit_price = amount (toleransi Rp1 per unit qty, minimal Rp1, karena `unit_price` dibulatkan ke rupiah; diubah 2026-12-19) | `ITEM_MISMATCH` per item |
| Tanggal | tidak di masa depan, tidak > 1 tahun lalu | `DATE_SUSPICIOUS` |
| Bukti sudah tercatat | `reference_no` (tanpa spasi) dan total sama dengan transaksi lain; hanya BCA dan QRIS (2026-12-23) | `ALREADY_RECORDED` (ditolak) |
| Mungkin duplikat | `reference_no` sama tetapi total berbeda, atau total sama dalam ±5 menit tanpa membandingkan nama (diubah 2026-12-23) | `POSSIBLE_DUPLICATE` |
| Status transfer | mengandung "Berhasil"/"Sukses"/"Success" | `TRANSFER_NOT_SUCCESS` |
| Keyakinan | field_confidence < 0,8 | `LOW_CONFIDENCE:<field>` |
| Tipe | `doc_type = unknown` | `UNSUPPORTED_DOCUMENT` |

**Rencana cadangan akurasi** (hanya jika evaluasi Fase 2 gagal target): kirim juga teks hasil ML Kit Text Recognition (on-device) sebagai petunjuk di prompt, atau ulang panggilan dengan model kelas Pro hanya untuk dokumen yang gagal validasi.

## 9. Layar v1

| Layar | Isi |
| --- | --- |
| Masuk / Daftar | Sesuai D4 |
| Onboarding | Dompet pertama → kategori (gate) |
| Beranda | Saldo per dompet, pengeluaran bulan ini, progres budget, tombol Scan & Tambah |
| Scan | Kamera auto-crop, galeri, pilihan jenis dokumen (otomatis/struk/BCA/QRIS) |
| Periksa transaksi | Field hasil AI, daftar item, set kategori per item, dompet, peringatan |
| Riwayat | Daftar transaksi, filter dompet/kategori/bulan, edit, hapus |
| Kategori | Pohon induk > sub, buat/ubah/arsipkan, ikon & warna, urutan |
| Dompet | Buat/ubah dompet, saldo awal, pindah dana manual |
| Laporan | Dibuka dari kartu "Pengeluaran bulan ini" di Beranda. Budget per kategori induk per bulan; grafik pengeluaran per kategori dan tren 6 bulan |

UI dalam Bahasa Indonesia. Format uang: `Rp25.000` (locale `id_ID`, tanpa desimal).

## 10. Roadmap & kriteria selesai

Kerjakan berurutan. Di akhir tiap fase: jalankan semua test, ringkas apa yang selesai, dan minta user konfirmasi sebelum fase berikutnya.

### Fase 1 — Fondasi
- [ ] Tanya D4 (login).
- [ ] Buat proyek Flutter (`app/`) dan struktur folder.
- [ ] Setup Supabase lokal (`supabase init`, `supabase start`) + migrasi skema Bagian 6 + RLS.
- [ ] Login/daftar + router guard.
- [ ] Buat `CLAUDE.md` berisi aturan kerja singkat proyek ini.
- **Selesai jika**: login berjalan di emulator Android; tes RLS membuktikan user B tidak bisa membaca/mengubah data user A.

### Fase 2 — Data uji & evaluasi model AI (sebelum UI scan)
- [ ] Tanya D7 (target akurasi) dan minta dataset dari user.
- [ ] Format ground truth JSON per gambar di `tools/eval/dataset/`.
- [ ] Implementasi `prompt.ts`, `schema.ts`, `normalize.ts`, `validate.ts` (bisa dipakai bersama oleh Edge Function dan skrip eval).
- [ ] `run_eval.ts`: hitung akurasi per field (total, tanggal, merchant, reference_no), F1 item (nama + amount), % dokumen lolos validasi total.
- [ ] Bandingkan minimal: Gemini Flash-Lite vs Groq Qwen 3.8 27B, keduanya tier gratis (Gemini Flash/Pro bila perlu). (diubah 2026-12-18)
- **Selesai jika**: target D7 tercapai; hasil dan model terpilih dicatat di `tools/eval/RESULTS.md`.

### Fase 3 — Inti pencatatan manual
- [x] Tanya D3 dan D5.
- [x] CRUD dompet, kategori (+ sub-kategori, arsip, template), gate kategori.
- [x] RPC `create_transaction_with_lines`; form manual pengeluaran/pemasukan dengan split; pindah dana; riwayat.
- [x] Isi setiap layar dibatasi lebar maksimum (±720 dp) dan diletakkan di tengah, supaya tetap rapi bila nanti dibuka di layar lebar (ditambahkan 2026-12-19).
- **Selesai jika**: semua jenis transaksi bisa dicatat, saldo dompet benar, kategori pengeluaran terakhir tidak bisa dihapus, scan terkunci tanpa kategori.

### Fase 4 — Scan struk
- [x] Tanya D1. (2026-12-23)
- [x] Deploy Edge Function `extract-document`.
- [x] Layar Scan (document scanner + galeri + kompresi).
- [x] Layar Periksa dengan split per item, sorotan peringatan, blokir simpan saat `TOTAL_MISMATCH` kecuali user memilih "Pakai total ini".
- [ ] Ukur D7 dari 10 struk asli itu: hasil AI sebelum dikoreksi dibanding hasil koreksi user. (ditunda 2026-12-23: user memilih mulai Fase 5 dulu; belum ada struk asli yang tersimpan)
- **Selesai jika**: 10 struk baru (di luar dataset uji) tercatat dengan benar.

### Fase 5 — Bukti BCA & QRIS
- [x] Tanya D2, D6, D8. (2026-12-23)
- [x] Dukungan tiga format BCA, deteksi duplikat via `reference_no`, pilihan pengeluaran vs pindah dana, biaya admin. (2026-12-24; diuji dengan bukti asli m-BCA: baca, simpan, biaya admin, dan penolakan scan kedua. myBCA dan KlikBCA belum diuji dengan bukti asli)
- [ ] Nomor referensi m-BCA sering tidak terbaca: 3 dari 4 bukti asli yang discan 2026-12-24 pukul 10.00-10.03 kosong, padahal nomornya tercetak. Yang terbaca hanya bukti BI-FAST. Tanpa nomor itu, scan kedua hanya diberi peringatan, tidak ditolak. Perbaikannya di `prompt.ts` dan butuh contoh gambar asli di `tools/eval/dataset/`.
- [x] QRIS. (dibuat dan dipasang ke cloud 2026-12-24; belum ada scan bukti asli)
- [x] Terima gambar dari menu Bagikan (Android; penghubung sendiri, lihat Bagian 4). (2026-12-24)
- [ ] Ukur akurasi dengan dataset uji berisi bukti asli. (belum ada contoh asli di dataset)
- **Selesai jika**: semua bukti di dataset uji terbaca; bukti yang sama ditolak saat discan kedua kali. **Ditutup atas permintaan user 2026-12-24** dengan dua butir di atas masih terbuka.

### Fase 6 — Budget, laporan, rilis Android
- [x] Budget per kategori induk per bulan + progres, termasuk "Salin dari bulan lalu". (2026-12-24; dipasang ke cloud dan dicoba user)
- [x] Grafik: pengeluaran per kategori (bulan terpilih), tren 6 bulan. (2026-12-24; dicoba user)
- [x] Ekspor CSV dari menu Akun (lihat Bagian 12). (2026-12-24; diuji Claude di emulator dengan data asli atas permintaan user, isinya sama dengan cloud; belum dibuka di Excel atau Google Sheets)
- [ ] Build rilis Android (APK atau Play Console internal testing).
- **Selesai jika**: dipakai harian 2 minggu tanpa bug yang menghilangkan data.

Setelah v1: port iOS (butuh akun Apple Developer), bank/e-wallet lain, **mode layar lebar** untuk melihat catatan keuangan di laptop/PC (riwayat transaksi dan grafik pengeluaran bulan ini per kategori; bentuknya, web atau aplikasi desktop, diputuskan nanti; ditambahkan 2026-12-19), fitur lain sesuai permintaan user.

**Demo web untuk portofolio** (ditambahkan 2026-12-26, atas permintaan user): dibangun, belum online. Aplikasi yang sama dengan data karangan, tanpa login. Ini bukan mode layar lebar; mode layar lebar tetap ditunda. Lihat `docs/superpowers/specs/2026-12-26-demo-web-portofolio-design.md`.

## 11. Pengujian

- Unit test: parser Rupiah, normalisasi tanggal, semua aturan validasi, logika alokasi pajak/diskon (setelah D1).
- Tes RLS: dua akun, coba baca/ubah data satu sama lain (harus gagal).
- Tes constraint: total ≠ jumlah baris ditolak; kategori terakhir tidak bisa dihapus; transfer tanpa `to_wallet_id` ditolak.
- Widget test: layar periksa (split item, total tidak cocok memblokir simpan), gate kategori.
- Evaluasi AI: `tools/eval/run_eval.ts` dijalankan ulang setiap kali prompt atau model berubah.
- Uji manual: foto redup, struk panjang (> 30 item), struk kusut/miring, screenshot m-BCA mode gelap.

## 12. Keamanan, privasi, biaya

- `GEMINI_API_KEY` dan `GROQ_API_KEY` **hanya** di Supabase secrets. Tidak boleh ada di kode Flutter, repo, atau log.
- Aplikasi hanya memakai anon/publishable key Supabase. Service role key tidak pernah masuk ke aplikasi.
- RLS di semua tabel; views memakai `security_invoker = true`.
- Gambar tidak disimpan di Storage maupun log.
- Opsional (disarankan): kunci aplikasi dengan biometrik/PIN (`local_auth`).
- Dataset uji berisi data pribadi: tambahkan `tools/eval/dataset/` ke `.gitignore`.
- Paket Supabase Free: proyek dijeda setelah 1 minggu tidak aktif dan **tanpa backup otomatis** → ekspor CSV di aplikasi (Fase 6), tanpa skrip `pg_dump`. CSV berisi semua transaksi; saldo awal dompet dan budget tidak ikut.
- Biaya AI: tier gratis = Rp0, dibatasi kuota harian (diubah 2026-12-18). Gemini Flash-Lite ±500 permintaan/hari (sumber pihak ketiga; angka pasti di halaman rate-limit AI Studio); Groq Qwen 3.8 27B 100 permintaan/hari, 8K token/menit, 200K token/hari (±40–50 dokumen/hari). Pemakaian pribadi beberapa scan/hari masuk kuota. Jika suatu saat berbayar: Gemini Flash ±US$0,01–0,02 per scan (US$1,50 / US$7,50 per 1 juta token), Groq Qwen US$0,80 / US$4,00 per 1 juta token.

## 13. Aturan kerja untuk Claude Code

1. Kerjakan satu fase dalam satu waktu; tunjukkan hasil dan minta konfirmasi user sebelum lanjut.
2. Tanyakan keputusan terbuka (Bagian 3) tepat sebelum fase yang membutuhkannya.
3. Tulis test bersama kode; jangan tandai tugas selesai jika test gagal.
4. Semua perubahan skema lewat file migrasi baru; jangan ubah migrasi yang sudah diterapkan.
5. Uang selalu `int`/`bigint` rupiah.
6. Teks UI Bahasa Indonesia; kode, nama variabel, dan komentar boleh Bahasa Inggris.
7. Bila dokumentasi library/API berbeda dari yang tertulis di sini (nama model Gemini/Groq, field schema, versi paket), ikuti dokumentasi terbaru dan catat perbedaannya ke user.
