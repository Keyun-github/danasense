-- Phase 3 database tests: v_wallet_balances and expense_total_between.
-- Each case that relies on deferred checks is one string ending in
-- `set constraints all immediate`. Returned ids are kept in custom settings
-- (test.*) so later assertions can read them.
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(37);

-- ---------------------------------------------------------------------------
-- Fixtures
-- ---------------------------------------------------------------------------
insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'a@example.test'),
  ('bbbbbbbb-0000-0000-0000-000000000001', 'b@example.test');

create function pg_temp.login_as(p_user uuid) returns void language sql as $$
  set constraints all deferred;
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  select set_config('role', 'authenticated', true);
$$;

create function pg_temp.logout() returns void language sql as $$
  select set_config('role', 'postgres', true);
  select set_config('request.jwt.claims', '', true);
$$;

-- Balance of one of A's wallets, by name.
create function pg_temp.bal(p_name text) returns bigint language sql as $$
  select balance from public.v_wallet_balances where name = p_name;
$$;

-- User B: one wallet with a transaction.
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
insert into public.wallets (id, name, kind, opening_balance_at) values
  ('b0000000-0000-0000-0000-00000000000a', 'B Dompet', 'cash', '2026-12-01 00:00+07');
insert into public.categories (id, name, type) values
  ('b1000000-0000-0000-0000-000000000001', 'B Makan', 'expense');
select public.create_transaction_with_lines(
  'expense', 'b0000000-0000-0000-0000-00000000000a', '2026-12-19 12:00+07',
  '[{"category_id": "b1000000-0000-0000-0000-000000000001", "amount": 7000}]'::jsonb);
set constraints all immediate;
set constraints all deferred;

-- User A: BCA (primary, inserted first), GoPay, Tunai with their opening dates.
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');
insert into public.wallets (id, name, kind, opening_balance, opening_balance_at) values
  ('a0000000-0000-0000-0000-00000000000a', 'BCA', 'bank', 1000000, '2026-12-19 10:00+07'),
  ('a0000000-0000-0000-0000-00000000000b', 'GoPay', 'ewallet', 100000, '2026-12-19 12:00+07'),
  ('a0000000-0000-0000-0000-00000000000c', 'Tunai', 'cash', 0, '2026-12-01 00:00+07');
insert into public.categories (id, name, type) values
  ('a1000000-0000-0000-0000-000000000001', 'Makan', 'expense'),
  ('a1000000-0000-0000-0000-000000000005', 'Gaji', 'income');

-- ---------------------------------------------------------------------------
-- Balances
-- ---------------------------------------------------------------------------
select lives_ok($$
  set constraints all deferred;
  select set_config('test.expense_id', public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000a', '2026-12-19 11:00+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 43000}]'::jsonb)::text, true);
  set constraints all immediate
$$, 'create expense 43000 on BCA');
select is(pg_temp.bal('BCA'), 957000::bigint, 'expense lowers the balance');

select lives_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000a', '2026-12-10 09:00+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 20000}]'::jsonb);
  set constraints all immediate
$$, 'create expense 20000 dated before the BCA opening');
select is(pg_temp.bal('BCA'), 957000::bigint, 'a transaction before the opening date is ignored');
select is(public.expense_total_between('2026-12-01+07', '2027-01-01+07'), 63000::bigint,
  'December expense total counts both expenses');

select lives_ok($$
  set constraints all deferred;
  select set_config('test.income_id', public.create_transaction_with_lines(
    'income', 'a0000000-0000-0000-0000-00000000000a', '2026-12-19 13:00+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000005", "amount": 5000000}]'::jsonb)::text, true);
  set constraints all immediate
$$, 'create income 5000000 on BCA');
select is(pg_temp.bal('BCA'), 5957000::bigint, 'income raises the balance');

select lives_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines(
    'transfer', 'a0000000-0000-0000-0000-00000000000a', '2026-12-19 11:30+07',
    '[]'::jsonb, 'a0000000-0000-0000-0000-00000000000b', 50000);
  set constraints all immediate
$$, 'create transfer 50000 BCA to GoPay at 11:30');
select is(pg_temp.bal('BCA'), 5907000::bigint,
  'transfer counts on the source side after its opening');
select is(pg_temp.bal('GoPay'), 100000::bigint,
  'transfer counts only where it is after opening_balance_at: not on GoPay');

select lives_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.expense_id')::uuid, 'a0000000-0000-0000-0000-00000000000c',
    '2026-12-19 11:00+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 43000}]'::jsonb);
  set constraints all immediate
$$, 'move the 43000 expense to Tunai');
select is(pg_temp.bal('BCA'), 5950000::bigint, 'BCA gets the expense back');
select is(pg_temp.bal('Tunai'), -43000::bigint, 'Tunai can go negative');

select lives_ok($$
  set constraints all deferred;
  delete from public.transactions where id = current_setting('test.income_id')::uuid;
  set constraints all immediate
$$, 'delete the income');
select is(pg_temp.bal('BCA'), 950000::bigint, 'deleting a transaction removes its effect');

-- ---------------------------------------------------------------------------
-- Monthly totals and dated edges
-- ---------------------------------------------------------------------------
select lives_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000b', '2027-01-05 09:00+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 7000}]'::jsonb);
  set constraints all immediate
$$, 'create a future-dated expense on GoPay');
select is(pg_temp.bal('GoPay'), 93000::bigint, 'future-dated transactions count in the balance');
select is(public.expense_total_between('2027-01-01+07', '2027-02-01+07'), 7000::bigint,
  'January total counts the future expense');

select lives_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000c', '2026-11-30 23:59+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]'::jsonb);
  set constraints all immediate
$$, 'create an expense just before December on Tunai');
select is(public.expense_total_between('2026-12-01+07', '2027-01-01+07'), 63000::bigint,
  'December total ignores November, the income and the transfer');
select is(public.expense_total_between('2026-11-01+07', '2026-12-01+07'), 1000::bigint,
  'November total counts the expense (half-open range)');
select is(pg_temp.bal('Tunai'), -43000::bigint,
  'an expense before the wallet opening does not change the balance');

select lives_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines(
    'transfer', 'a0000000-0000-0000-0000-00000000000a', '2026-12-20 09:00+07',
    '[]'::jsonb, 'a0000000-0000-0000-0000-00000000000c', 10000);
  set constraints all immediate
$$, 'create transfer 10000 BCA to Tunai, after both openings');
select is(pg_temp.bal('BCA'), 940000::bigint, 'a transfer lowers the source balance');
select is(pg_temp.bal('Tunai'), -33000::bigint, 'a transfer raises the destination balance');

-- ---------------------------------------------------------------------------
-- Archived wallets, types
-- ---------------------------------------------------------------------------
select lives_ok($$
  update public.wallets set archived = true where id = 'a0000000-0000-0000-0000-00000000000b'
$$, 'archive GoPay');
select is(
  (select archived::text || '/' || balance::text from public.v_wallet_balances where name = 'GoPay'),
  'true/93000', 'an archived wallet still appears with its balance');
select table_privs_are('public', 'v_wallet_balances', 'authenticated', ARRAY['SELECT'],
  'authenticated can only select from v_wallet_balances');
select table_privs_are('public', 'v_wallet_balances', 'anon', ARRAY[]::text[],
  'anon has no privileges on v_wallet_balances');
select throws_ok(
  $$update public.v_wallet_balances set name = 'x'$$,
  '42501', null, 'updating through v_wallet_balances is denied');
select is((select pg_typeof(balance)::text from public.v_wallet_balances limit 1),
  'bigint', 'balance is bigint');

-- ---------------------------------------------------------------------------
-- Isolation
-- ---------------------------------------------------------------------------
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
select is((select string_agg(name || ':' || balance, ',') from public.v_wallet_balances),
  'B Dompet:-7000', 'B sees only B''s wallets');
select is(public.expense_total_between('2026-12-01+07', '2027-02-01+07'), 7000::bigint,
  'B''s total contains only B''s expenses');

-- ---------------------------------------------------------------------------
-- Cascade
-- ---------------------------------------------------------------------------
select pg_temp.logout();
select lives_ok($$
  set constraints all deferred;
  delete from auth.users where id = 'aaaaaaaa-0000-0000-0000-000000000001';
  set constraints all immediate
$$, 'deleting the auth user cascades');
select is((select count(*)::int from public.wallets
            where user_id = 'aaaaaaaa-0000-0000-0000-000000000001'), 0, 'A''s wallets are gone');
select is((select count(*)::int from public.categories
            where user_id = 'aaaaaaaa-0000-0000-0000-000000000001'), 0, 'A''s categories are gone');
select is((select count(*)::int from public.transactions
            where user_id = 'aaaaaaaa-0000-0000-0000-000000000001'), 0, 'A''s transactions are gone');

select * from finish();
rollback;
