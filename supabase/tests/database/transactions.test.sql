-- Phase 3 database tests: transaction integrity (line totals, line types, transfer rules).
-- Deferred checks are fired inside each test string with `set constraints all immediate`.
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(14);

-- ---------------------------------------------------------------------------
-- Fixtures: user A with two wallets, an expense and an income category, and two
-- balanced expenses (X and Y, each 30000 = 10000 + 20000).
-- ---------------------------------------------------------------------------
insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'a@example.test');

create function pg_temp.login_as(p_user uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  select set_config('role', 'authenticated', true);
$$;

select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');

insert into public.wallets (id, name, kind) values
  ('a0000000-0000-0000-0000-00000000000a', 'BCA', 'bank'),
  ('a0000000-0000-0000-0000-00000000000b', 'Tunai', 'cash');
insert into public.categories (id, name, type) values
  ('a1000000-0000-0000-0000-000000000001', 'Makan', 'expense'),
  ('a1000000-0000-0000-0000-000000000002', 'Gaji', 'income');

insert into public.transactions (id, type, wallet_id, occurred_at, total_amount, source) values
  ('a3000000-0000-0000-0000-00000000000a', 'expense', 'a0000000-0000-0000-0000-00000000000a', now(), 30000, 'manual'),
  ('a3000000-0000-0000-0000-00000000000b', 'expense', 'a0000000-0000-0000-0000-00000000000a', now(), 30000, 'manual');
insert into public.transaction_lines (id, transaction_id, category_id, amount) values
  ('a4000000-0000-0000-0000-0000000000a1', 'a3000000-0000-0000-0000-00000000000a', 'a1000000-0000-0000-0000-000000000001', 10000),
  ('a4000000-0000-0000-0000-0000000000a2', 'a3000000-0000-0000-0000-00000000000a', 'a1000000-0000-0000-0000-000000000001', 20000),
  ('a4000000-0000-0000-0000-0000000000b1', 'a3000000-0000-0000-0000-00000000000b', 'a1000000-0000-0000-0000-000000000001', 10000),
  ('a4000000-0000-0000-0000-0000000000b2', 'a3000000-0000-0000-0000-00000000000b', 'a1000000-0000-0000-0000-000000000001', 20000);

-- Fixtures are balanced: firing the deferred checks now must pass.
select lives_ok($$ set constraints all immediate $$, 'fixtures are balanced');

-- ---------------------------------------------------------------------------
-- Totals
-- ---------------------------------------------------------------------------
select lives_ok($$
  set constraints all deferred;
  insert into public.transactions (id, type, wallet_id, occurred_at, total_amount)
  values ('a3000000-0000-0000-0000-000000000001', 'expense', 'a0000000-0000-0000-0000-00000000000a', now(), 30000);
  insert into public.transaction_lines (transaction_id, category_id, amount) values
    ('a3000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001', 10000),
    ('a3000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001', 20000);
  set constraints all immediate
$$, 'expense whose lines sum to the total is accepted');

select throws_ok($$
  set constraints all deferred;
  insert into public.transactions (id, type, wallet_id, occurred_at, total_amount)
  values ('a3000000-0000-0000-0000-000000000002', 'expense', 'a0000000-0000-0000-0000-00000000000a', now(), 30000);
  insert into public.transaction_lines (transaction_id, category_id, amount) values
    ('a3000000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000001', 10000),
    ('a3000000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000001', 15000);
  set constraints all immediate
$$, 'DS301', null, 'lines that do not sum to the total are rejected');

select throws_ok($$
  set constraints all deferred;
  insert into public.transactions (id, type, wallet_id, occurred_at, total_amount)
  values ('a3000000-0000-0000-0000-000000000003', 'expense', 'a0000000-0000-0000-0000-00000000000a', now(), 30000);
  set constraints all immediate
$$, 'DS301', null, 'expense without lines is rejected');

select throws_ok($$
  set constraints all deferred;
  update public.transaction_lines set amount = 1 where id = 'a4000000-0000-0000-0000-0000000000a1';
  set constraints all immediate
$$, 'DS301', null, 'changing a line amount so the sum breaks is rejected');

select throws_ok($$
  set constraints all deferred;
  update public.transactions set total_amount = 1 where id = 'a3000000-0000-0000-0000-00000000000a';
  set constraints all immediate
$$, 'DS301', null, 'changing the total so the sum breaks is rejected');

select throws_ok($$
  set constraints all deferred;
  delete from public.transaction_lines where id = 'a4000000-0000-0000-0000-0000000000a1';
  set constraints all immediate
$$, 'DS301', null, 'deleting one line so the sum breaks is rejected');

select lives_ok($$
  set constraints all deferred;
  delete from public.transactions where id = 'a3000000-0000-0000-0000-00000000000a';
  set constraints all immediate
$$, 'deleting a whole transaction (lines cascade) is accepted');

select throws_ok($$
  set constraints all deferred;
  update public.transaction_lines set transaction_id = 'a3000000-0000-0000-0000-000000000001'
   where id = 'a4000000-0000-0000-0000-0000000000b1';
  set constraints all immediate
$$, 'DS301', null, 'moving a line to another transaction re-checks both');

-- ---------------------------------------------------------------------------
-- Line category type and transfer rules
-- ---------------------------------------------------------------------------
select throws_ok($$
  insert into public.transaction_lines (transaction_id, category_id, amount)
  values ('a3000000-0000-0000-0000-00000000000b', 'a1000000-0000-0000-0000-000000000002', 5000)
$$, 'DS203', null, 'expense line with an income category is rejected');

select throws_ok($$
  insert into public.transactions (id, type, wallet_id, to_wallet_id, occurred_at, total_amount)
  values ('a3000000-0000-0000-0000-000000000004', 'transfer', 'a0000000-0000-0000-0000-00000000000a',
          'a0000000-0000-0000-0000-00000000000b', now(), 50000);
  insert into public.transaction_lines (transaction_id, category_id, amount)
  values ('a3000000-0000-0000-0000-000000000004', 'a1000000-0000-0000-0000-000000000001', 50000)
$$, 'DS302', null, 'transfer with a line is rejected');

select throws_ok($$
  insert into public.transactions (id, type, wallet_id, to_wallet_id, occurred_at, total_amount)
  values ('a3000000-0000-0000-0000-000000000005', 'transfer', 'a0000000-0000-0000-0000-00000000000a',
          'a0000000-0000-0000-0000-00000000000b', now(), 0)
$$, 'DS303', null, 'transfer with total 0 is rejected');

select lives_ok($$
  set constraints all deferred;
  insert into public.transactions (id, type, wallet_id, to_wallet_id, occurred_at, total_amount)
  values ('a3000000-0000-0000-0000-000000000006', 'transfer', 'a0000000-0000-0000-0000-00000000000a',
          'a0000000-0000-0000-0000-00000000000b', now(), 50000);
  set constraints all immediate
$$, 'transfer with a positive total and no lines is accepted');

select throws_ok($$
  update public.transactions set type = 'income' where id = 'a3000000-0000-0000-0000-00000000000b'
$$, 'DS304', null, 'changing a transaction type is rejected');

select * from finish();
rollback;
