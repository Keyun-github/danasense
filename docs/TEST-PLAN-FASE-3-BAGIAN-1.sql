-- Skenario Fase 3 Bagian 1 (bagian B di docs/TEST-PLAN-FASE-3-BAGIAN-1.md).
--
-- Meniru pemakaian sehari-hari dua user di database LOKAL dan mencetak
-- LOLOS / GAGAL per langkah. Semua data dibuang di akhir (rollback).
--
-- Jalankan dari root repo, setelah `supabase db start`:
--   docker exec -i supabase_db_danasense psql -U postgres < docs/TEST-PLAN-FASE-3-BAGIAN-1.sql

\set QUIET on
\set ON_ERROR_STOP on
\pset tuples_only on
\pset format unaligned

begin;

insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'a@example.test'),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'b@example.test');

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create function pg_temp.login_as(p_user uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end;
$$;

-- Compares a result with the expected value.
create function pg_temp.cek(p_id text, p_label text, p_got text, p_want text)
returns text language sql as $$
  select case when p_got is not distinct from p_want
    then 'LOLOS  ' || p_id || '  ' || p_label || ': ' || coalesce(p_got, '(kosong)')
    else 'GAGAL  ' || p_id || '  ' || p_label || ': ' || coalesce(p_got, '(kosong)')
         || '  <-- seharusnya ' || coalesce(p_want, '(kosong)')
  end;
$$;

-- Runs a statement the way a commit would (deferred checks included).
-- Returns 'berhasil' or the error code; a failed statement changes nothing.
create function pg_temp.coba(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  set constraints all immediate;
  set constraints all deferred;
  return 'berhasil';
exception when others then
  return sqlstate;
end;
$$;

create function pg_temp.dompet(p_name text) returns uuid language sql as $$
  select id from public.wallets where name = p_name;
$$;
create function pg_temp.kategori(p_name text) returns uuid language sql as $$
  select id from public.categories where name = p_name;
$$;
create function pg_temp.transaksi(p_note text) returns uuid language sql as $$
  select id from public.transactions where note = p_note;
$$;
create function pg_temp.saldo(p_name text) returns text language sql as $$
  select balance::text from public.v_wallet_balances where name = p_name;
$$;
create function pg_temp.utama() returns text language sql as $$
  select string_agg(name, ',' order by name) from public.wallets where is_primary;
$$;
create function pg_temp.baris(p_category text, p_amount bigint) returns jsonb language sql as $$
  select jsonb_build_array(jsonb_build_object(
    'category_id', pg_temp.kategori(p_category), 'amount', p_amount));
$$;

-- ---------------------------------------------------------------------------
-- User A: dompet dan kategori pertama
-- ---------------------------------------------------------------------------
do $$ begin perform pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001'); end $$;

select pg_temp.cek('B1a', 'gate dompet sebelum ada dompet', public.has_active_wallet()::text, 'false');
select pg_temp.cek('B1b', 'buat tiga dompet', pg_temp.coba($$
  insert into public.wallets (name, kind, opening_balance, opening_balance_at) values
    ('BCA', 'bank', 1000000, '2026-12-19 10:00+07'),
    ('GoPay', 'ewallet', 100000, '2026-12-19 12:00+07'),
    ('Tunai', 'cash', 0, '2026-12-01 00:00+07')
$$), 'berhasil');
select pg_temp.cek('B1c', 'gate dompet terbuka', public.has_active_wallet()::text, 'true');
select pg_temp.cek('B1d', 'dompet pertama jadi utama', pg_temp.utama(), 'BCA');

select pg_temp.cek('B2a', 'gate kategori sebelum ada kategori', public.has_active_expense_category()::text, 'false');
select pg_temp.cek('B2b', 'buat kategori', pg_temp.coba($$
  insert into public.categories (name, type) values
    ('Makan', 'expense'), ('Transport', 'expense'), ('Gaji', 'income');
  insert into public.categories (name, type, parent_id)
    values ('Kopi', 'expense', pg_temp.kategori('Makan'))
$$), 'berhasil');
select pg_temp.cek('B2c', 'gate kategori terbuka', public.has_active_expense_category()::text, 'true');

-- ---------------------------------------------------------------------------
-- Transaksi dan saldo
-- ---------------------------------------------------------------------------
select pg_temp.cek('B3a', 'belanja 2 baris (18000 + 25000) dari BCA', pg_temp.coba($$
  select public.create_transaction_with_lines('expense', pg_temp.dompet('BCA'), '2026-12-19 13:00+07',
    pg_temp.baris('Kopi', 18000) || pg_temp.baris('Transport', 25000), p_note => 'belanja')
$$), 'berhasil');
select pg_temp.cek('B3b', 'total dihitung dari baris',
  (select total_amount::text from public.transactions where note = 'belanja'), '43000');
select pg_temp.cek('B3c', 'saldo BCA', pg_temp.saldo('BCA'), '957000');

select pg_temp.cek('B4a', 'belanja 7000 tepat di waktu saldo awal', pg_temp.coba($$
  select public.create_transaction_with_lines('expense', pg_temp.dompet('BCA'), '2026-12-19 10:00+07',
    pg_temp.baris('Kopi', 7000), p_note => 'tepat')
$$), 'berhasil');
select pg_temp.cek('B4b', 'saldo BCA ikut berkurang', pg_temp.saldo('BCA'), '950000');

select pg_temp.cek('B5a', 'belanja 20000 sebelum waktu saldo awal', pg_temp.coba($$
  select public.create_transaction_with_lines('expense', pg_temp.dompet('BCA'), '2026-12-19 09:59+07',
    pg_temp.baris('Kopi', 20000), p_note => 'lama')
$$), 'berhasil');
select pg_temp.cek('B5b', 'saldo BCA tidak berubah', pg_temp.saldo('BCA'), '950000');

select pg_temp.cek('B6a', 'pindah dana 50000 BCA ke GoPay', pg_temp.coba($$
  select public.create_transaction_with_lines('transfer', pg_temp.dompet('BCA'), '2026-12-19 14:00+07',
    p_to_wallet_id => pg_temp.dompet('GoPay'), p_amount => 50000, p_note => 'isi gopay')
$$), 'berhasil');
select pg_temp.cek('B6b', 'saldo BCA berkurang', pg_temp.saldo('BCA'), '900000');
select pg_temp.cek('B6c', 'saldo GoPay bertambah', pg_temp.saldo('GoPay'), '150000');

select pg_temp.cek('B7a', 'pindah dana 5000 GoPay ke BCA sebelum saldo awal GoPay', pg_temp.coba($$
  select public.create_transaction_with_lines('transfer', pg_temp.dompet('GoPay'), '2026-12-19 11:30+07',
    p_to_wallet_id => pg_temp.dompet('BCA'), p_amount => 5000, p_note => 'balik')
$$), 'berhasil');
select pg_temp.cek('B7b', 'saldo BCA bertambah', pg_temp.saldo('BCA'), '905000');
select pg_temp.cek('B7c', 'saldo GoPay tidak berubah', pg_temp.saldo('GoPay'), '150000');

select pg_temp.cek('B8a', 'ganti dompet belanja dari BCA ke Tunai', pg_temp.coba($$
  select public.update_transaction_with_lines(pg_temp.transaksi('belanja'), pg_temp.dompet('Tunai'),
    '2026-12-19 13:00+07', pg_temp.baris('Kopi', 18000) || pg_temp.baris('Transport', 25000),
    p_note => 'belanja')
$$), 'berhasil');
select pg_temp.cek('B8b', 'saldo BCA kembali', pg_temp.saldo('BCA'), '948000');
select pg_temp.cek('B8c', 'saldo Tunai berkurang', pg_temp.saldo('Tunai'), '-43000');

select pg_temp.cek('B9a', 'hapus pindah dana 50000', pg_temp.coba($$
  delete from public.transactions where note = 'isi gopay'
$$), 'berhasil');
select pg_temp.cek('B9b', 'saldo BCA', pg_temp.saldo('BCA'), '998000');
select pg_temp.cek('B9c', 'saldo GoPay', pg_temp.saldo('GoPay'), '100000');

select pg_temp.cek('B10a', 'mundurkan waktu saldo awal BCA ke 09:00', pg_temp.coba($$
  update public.wallets set opening_balance_at = '2026-12-19 09:00+07' where name = 'BCA'
$$), 'berhasil');
select pg_temp.cek('B10b', 'belanja lama 20000 kini terhitung', pg_temp.saldo('BCA'), '978000');

select pg_temp.cek('B11', 'pengeluaran Desember tanpa pindah dana',
  public.expense_total_between('2026-12-01 00:00+07', '2027-01-01 00:00+07')::text, '70000');

-- ---------------------------------------------------------------------------
-- Dompet utama dan arsip
-- ---------------------------------------------------------------------------
select pg_temp.cek('B12a', 'arsipkan dompet utama ditolak', pg_temp.coba($$
  update public.wallets set archived = true where name = 'BCA'
$$), 'DS102');
select pg_temp.cek('B12b', 'kosongkan dompet utama ditolak', pg_temp.coba($$
  update public.wallets set is_primary = false where is_primary
$$), 'DS103');
select pg_temp.cek('B12c', 'jadikan GoPay utama', pg_temp.coba($$
  select public.set_primary_wallet(pg_temp.dompet('GoPay'))
$$), 'berhasil');
select pg_temp.cek('B12d', 'pilih GoPay lagi', pg_temp.coba($$
  select public.set_primary_wallet(pg_temp.dompet('GoPay'))
$$), 'berhasil');
select pg_temp.cek('B12e', 'hanya satu dompet utama', pg_temp.utama(), 'GoPay');
select pg_temp.cek('B12f', 'arsipkan lalu pulihkan BCA', pg_temp.coba($$
  update public.wallets set archived = true where name = 'BCA';
  update public.wallets set archived = false where name = 'BCA'
$$), 'berhasil');
select pg_temp.cek('B12g', 'GoPay tetap utama', pg_temp.utama(), 'GoPay');

select pg_temp.cek('B13a', 'arsipkan Tunai', pg_temp.coba($$
  update public.wallets set archived = true where name = 'Tunai'
$$), 'berhasil');
select pg_temp.cek('B13b', 'transaksi baru di dompet arsip ditolak', pg_temp.coba($$
  select public.create_transaction_with_lines('expense', pg_temp.dompet('Tunai'), now(),
    pg_temp.baris('Kopi', 1000))
$$), 'DS101');
select pg_temp.cek('B13c', 'ubah transaksi lama di dompet arsip', pg_temp.coba($$
  select public.update_transaction_with_lines(pg_temp.transaksi('belanja'), pg_temp.dompet('Tunai'),
    '2026-12-19 13:00+07', pg_temp.baris('Kopi', 40000), p_note => 'belanja')
$$), 'berhasil');
select pg_temp.cek('B13d', 'saldo dompet arsip tetap dihitung', pg_temp.saldo('Tunai'), '-40000');

-- ---------------------------------------------------------------------------
-- Kategori
-- ---------------------------------------------------------------------------
select pg_temp.cek('B14a', 'arsipkan Makan', pg_temp.coba($$
  update public.categories set archived = true where name = 'Makan'
$$), 'berhasil');
select pg_temp.cek('B14b', 'sub Kopi ikut terarsip',
  (select archived::text from public.categories where name = 'Kopi'), 'true');
select pg_temp.cek('B14c', 'pulihkan Kopi di bawah induk arsip ditolak', pg_temp.coba($$
  update public.categories set archived = false where name = 'Kopi'
$$), 'DS204');
select pg_temp.cek('B14d', 'baris baru dengan kategori arsip ditolak', pg_temp.coba($$
  select public.create_transaction_with_lines('expense', pg_temp.dompet('BCA'), now(),
    pg_temp.baris('Kopi', 1000))
$$), 'DS202');
select pg_temp.cek('B14e', 'arsipkan kategori pengeluaran terakhir ditolak', pg_temp.coba($$
  update public.categories set archived = true where name = 'Transport'
$$), 'DS201');
select pg_temp.cek('B14f', 'hapus induk yang punya sub ditolak', pg_temp.coba($$
  delete from public.categories where name = 'Makan'
$$), '23503');

-- ---------------------------------------------------------------------------
-- Input salah: tidak ada yang tersimpan
-- ---------------------------------------------------------------------------
select pg_temp.cek('B15a', 'tanpa tanggal ditolak', pg_temp.coba($$
  select public.create_transaction_with_lines('expense', pg_temp.dompet('BCA'), null,
    pg_temp.baris('Transport', 1000))
$$), '23502');
select pg_temp.cek('B15b', 'angka terlalu besar ditolak', pg_temp.coba($$
  select public.create_transaction_with_lines('expense', pg_temp.dompet('BCA'), now(),
    jsonb_build_array(jsonb_build_object('category_id', pg_temp.kategori('Transport'), 'amount', 1e30)))
$$), '22003');
select pg_temp.cek('B15c', 'jumlah transaksi tetap 4',
  (select count(*)::text from public.transactions), '4');

-- ---------------------------------------------------------------------------
-- User B tidak bisa melihat atau memakai data A; tamu tidak bisa apa-apa
-- ---------------------------------------------------------------------------
do $$ begin
  perform set_config('test.bca', pg_temp.dompet('BCA')::text, true);
  perform pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000002');
end $$;

select pg_temp.cek('B16a', 'B melihat dompet A', (select count(*)::text from public.v_wallet_balances), '0');
select pg_temp.cek('B16b', 'B melihat pengeluaran A',
  public.expense_total_between('2026-12-01 00:00+07', '2027-01-01 00:00+07')::text, '0');
select pg_temp.cek('B16c', 'B menjadikan dompet A utama ditolak', pg_temp.coba($$
  select public.set_primary_wallet(current_setting('test.bca')::uuid)
$$), 'P0002');
select pg_temp.cek('B16d', 'B mencatat dari dompet A ditolak', pg_temp.coba($$
  insert into public.categories (name, type) values ('B Makan', 'expense');
  select public.create_transaction_with_lines('expense', current_setting('test.bca')::uuid, now(),
    pg_temp.baris('B Makan', 1000))
$$), '42501');

do $$ begin
  perform set_config('request.jwt.claims', '', true);
  perform set_config('role', 'anon', true);
end $$;
select pg_temp.cek('B17a', 'tamu membaca saldo ditolak',
  pg_temp.coba('select * from public.v_wallet_balances'), '42501');
select pg_temp.cek('B17b', 'tamu mencatat transaksi ditolak', pg_temp.coba($$
  select public.create_transaction_with_lines('expense', current_setting('test.bca')::uuid, now())
$$), '42501');

rollback;
