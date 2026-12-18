-- Phase 1 database tests: Row Level Security + ownership + basic constraints.
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(32);

-- ---------------------------------------------------------------------------
-- Fixtures: two users, A and B.
-- ---------------------------------------------------------------------------
insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'a@example.test'),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'b@example.test');

create function pg_temp.login_as(p_user uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  select set_config('role', 'authenticated', true);
$$;

create function pg_temp.logout() returns void language sql as $$
  select set_config('role', 'postgres', true);
  select set_config('request.jwt.claims', '', true);
$$;

-- User A's data (inserted through RLS, as A)
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');

select ok(not public.has_active_expense_category(),
  'A has no expense category before creating one');

insert into public.wallets (id, name, kind, opening_balance)
values ('a0000000-0000-0000-0000-00000000000a', 'BCA A', 'bank', 1000000);
insert into public.wallets (id, name, kind)
values ('a0000000-0000-0000-0000-00000000000b', 'Tunai A', 'cash');

insert into public.categories (id, name, type)
values ('a1000000-0000-0000-0000-000000000001', 'Makan', 'expense');
insert into public.categories (id, parent_id, name, type)
values ('a1000000-0000-0000-0000-000000000002',
        'a1000000-0000-0000-0000-000000000001', 'Kopi', 'expense');
insert into public.categories (id, name, type)
values ('a1000000-0000-0000-0000-000000000003', 'Gaji', 'income');

insert into public.extractions (id, doc_type, model, raw_json)
values ('a2000000-0000-0000-0000-000000000001', 'receipt', 'test-model', '{}');

insert into public.transactions (id, type, wallet_id, occurred_at, total_amount, source, reference_no)
values ('a3000000-0000-0000-0000-000000000001', 'expense',
        'a0000000-0000-0000-0000-00000000000a', now(), 25000, 'receipt', 'REF-001');
insert into public.transaction_lines (transaction_id, category_id, description, amount)
values ('a3000000-0000-0000-0000-000000000001',
        'a1000000-0000-0000-0000-000000000002', 'Es kopi', 25000);
insert into public.budgets (category_id, month, amount)
values ('a1000000-0000-0000-0000-000000000001', '2026-12-01', 1500000);

select ok(public.has_active_expense_category(),
  'A has an active expense category');
select is((select count(*)::int from public.wallets), 2, 'A sees own wallets');

-- ---------------------------------------------------------------------------
-- User B cannot read A's data
-- ---------------------------------------------------------------------------
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000002');

select is_empty('select id from public.wallets', 'B cannot read A''s wallets');
select is_empty('select id from public.categories', 'B cannot read A''s categories');
select is_empty('select id from public.extractions', 'B cannot read A''s extractions');
select is_empty('select id from public.transactions', 'B cannot read A''s transactions');
select is_empty('select id from public.transaction_lines', 'B cannot read A''s lines');
select is_empty('select id from public.budgets', 'B cannot read A''s budgets');
select ok(not public.has_active_expense_category(),
  'A''s categories do not count for B''s gate');

-- ---------------------------------------------------------------------------
-- User B cannot change or delete A's data
-- ---------------------------------------------------------------------------
select is_empty(
  $$ update public.wallets set name = 'diretas' where id = 'a0000000-0000-0000-0000-00000000000a' returning id $$,
  'B cannot update A''s wallet');
select is_empty(
  $$ update public.transactions set total_amount = 1 where id = 'a3000000-0000-0000-0000-000000000001' returning id $$,
  'B cannot update A''s transaction');
select is_empty(
  $$ update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000001' returning id $$,
  'B cannot archive A''s category');
select is_empty(
  $$ delete from public.transaction_lines returning id $$,
  'B cannot delete A''s lines');
select is_empty(
  $$ delete from public.wallets where id = 'a0000000-0000-0000-0000-00000000000b' returning id $$,
  'B cannot delete A''s wallet');
select is_empty(
  $$ delete from public.budgets returning id $$,
  'B cannot delete A''s budgets');

-- ---------------------------------------------------------------------------
-- User B cannot write rows that belong to A or point at A's rows
-- ---------------------------------------------------------------------------
select throws_ok(
  $$ insert into public.wallets (user_id, name, kind)
     values ('aaaaaaaa-0000-0000-0000-000000000001', 'Titipan', 'cash') $$,
  '42501', null, 'B cannot insert a row owned by A');

insert into public.wallets (id, name, kind)
values ('b0000000-0000-0000-0000-00000000000a', 'Dompet B', 'cash');
insert into public.categories (id, name, type)
values ('b1000000-0000-0000-0000-000000000001', 'Belanja B', 'expense');

select throws_ok(
  $$ update public.wallets set user_id = 'aaaaaaaa-0000-0000-0000-000000000001'
     where id = 'b0000000-0000-0000-0000-00000000000a' $$,
  '42501', null, 'B cannot hand a row over to A');

select throws_ok(
  $$ insert into public.transactions (type, wallet_id, occurred_at, total_amount)
     values ('expense', 'a0000000-0000-0000-0000-00000000000a', now(), 1000) $$,
  '42501', null, 'B cannot record a transaction on A''s wallet');

select throws_ok(
  $$ insert into public.transactions (type, wallet_id, to_wallet_id, occurred_at, total_amount)
     values ('transfer', 'b0000000-0000-0000-0000-00000000000a',
             'a0000000-0000-0000-0000-00000000000a', now(), 1000) $$,
  '42501', null, 'B cannot transfer into A''s wallet');

select throws_ok(
  $$ insert into public.transaction_lines (transaction_id, category_id, amount)
     values ('a3000000-0000-0000-0000-000000000001',
             'b1000000-0000-0000-0000-000000000001', 1000) $$,
  '42501', null, 'B cannot add a line to A''s transaction');

insert into public.transactions (id, type, wallet_id, occurred_at, total_amount)
values ('b3000000-0000-0000-0000-000000000001', 'expense',
        'b0000000-0000-0000-0000-00000000000a', now(), 1000);

select throws_ok(
  $$ insert into public.transaction_lines (transaction_id, category_id, amount)
     values ('b3000000-0000-0000-0000-000000000001',
             'a1000000-0000-0000-0000-000000000001', 1000) $$,
  '42501', null, 'B cannot use A''s category on a line');

select throws_ok(
  $$ insert into public.budgets (category_id, month, amount)
     values ('a1000000-0000-0000-0000-000000000001', '2026-12-01', 100) $$,
  '42501', null, 'B cannot budget A''s category');

select throws_ok(
  $$ insert into public.categories (parent_id, name, type)
     values ('a1000000-0000-0000-0000-000000000001', 'Numpang', 'expense') $$,
  '42501', null, 'B cannot create a sub-category under A''s category');

-- Same-key reference numbers are per user: B may reuse A's reference_no.
select lives_ok(
  $$ insert into public.transactions (type, wallet_id, occurred_at, total_amount, source, reference_no)
     values ('expense', 'b0000000-0000-0000-0000-00000000000a', now(), 1000, 'receipt', 'REF-001') $$,
  'reference_no uniqueness is per user');

-- ---------------------------------------------------------------------------
-- Constraints (as A)
-- ---------------------------------------------------------------------------
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');

select throws_ok(
  $$ insert into public.categories (parent_id, name, type)
     values ('a1000000-0000-0000-0000-000000000002', 'Level 3', 'expense') $$,
  '23514', null, 'categories are limited to 2 levels');

select throws_ok(
  $$ insert into public.categories (parent_id, name, type)
     values ('a1000000-0000-0000-0000-000000000001', 'Bonus', 'income') $$,
  '23514', null, 'a sub-category must have its parent''s type');

select throws_ok(
  $$ insert into public.transactions (type, wallet_id, occurred_at, total_amount)
     values ('transfer', 'a0000000-0000-0000-0000-00000000000a', now(), 1000) $$,
  '23514', null, 'a transfer needs a destination wallet');

select throws_ok(
  $$ insert into public.transactions (type, wallet_id, occurred_at, total_amount, source, reference_no)
     values ('expense', 'a0000000-0000-0000-0000-00000000000a', now(), 1000, 'receipt', 'REF-001') $$,
  '23505', null, 'the same reference_no cannot be recorded twice');

select throws_ok(
  $$ insert into public.budgets (category_id, month, amount)
     values ('a1000000-0000-0000-0000-000000000001', '2026-12-15', 1000) $$,
  '23514', null, 'budget month must be the first day of the month');

-- A's data is untouched by B's attempts
select is(
  (select name from public.wallets where id = 'a0000000-0000-0000-0000-00000000000a'),
  'BCA A', 'A''s wallet name is unchanged');

-- ---------------------------------------------------------------------------
-- Anonymous users get nothing
-- ---------------------------------------------------------------------------
select pg_temp.logout();
set local role anon;
select throws_ok('select id from public.wallets', '42501', null,
  'anon cannot read wallets');

select * from finish();
rollback;
