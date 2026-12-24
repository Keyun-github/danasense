-- Phase 6 database tests: expense_by_category and the rules for budgets.
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(23);

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create function pg_temp.login_as(p_user uuid) returns void language sql as $$
  set constraints all deferred;
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  select set_config('role', 'authenticated', true);
$$;

create function pg_temp.cat(p_name text) returns uuid language sql stable as $$
  select id from public.categories where name = p_name;
$$;

-- November and December 2026 in WIB.
create function pg_temp.bounds() returns timestamptz[] language sql immutable as $$
  select array['2026-11-01 00:00+07', '2026-12-01 00:00+07', '2027-01-01 00:00+07']::timestamptz[];
$$;

-- "period/category/amount" of every row, in order.
create function pg_temp.report(p_bounds timestamptz[]) returns text language sql stable as $$
  select string_agg(concat_ws('/', r.period, c.name, r.amount), ',' order by r.period, c.name)
    from public.expense_by_category(p_bounds) r
    join public.categories c on c.id = r.category_id;
$$;

create function pg_temp.spend(p_at timestamptz, p_category text, p_amount bigint)
returns uuid language sql as $$
  set constraints all deferred;
  select public.create_transaction_with_lines(
    p_type => 'expense', p_wallet_id => (select id from public.wallets where name = 'BCA'),
    p_occurred_at => p_at,
    p_lines => jsonb_build_array(
      jsonb_build_object('category_id', pg_temp.cat(p_category), 'amount', p_amount)));
$$;

create function pg_temp.budget_of(p_name text) returns text language sql stable as $$
  select string_agg(concat_ws('/', month, amount), ',' order by month)
    from public.budgets where category_id = pg_temp.cat(p_name);
$$;

-- ---------------------------------------------------------------------------
-- Fixtures
-- ---------------------------------------------------------------------------
insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'a@example.test'),
  ('bbbbbbbb-0000-0000-0000-000000000001', 'b@example.test');

-- User B spends in December too.
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
insert into public.wallets (name, kind) values ('BCA', 'bank');
insert into public.categories (name, type) values ('Makan', 'expense');
select pg_temp.spend('2026-12-19 12:00+07', 'Makan', 7000);

-- User A: the opening balance is of 10 December, after some of the expenses.
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');
insert into public.wallets (name, kind, opening_balance, opening_balance_at) values
  ('BCA', 'bank', 1000000, '2026-12-10'),
  ('GoPay', 'ewallet', 0, '2026-12-10');
insert into public.categories (name, type) values
  ('Makan', 'expense'), ('Transport', 'expense'), ('Biaya bank', 'expense'),
  ('Lama', 'expense'), ('Gaji', 'income');
insert into public.categories (name, type, parent_id)
  values ('Kopi', 'expense', pg_temp.cat('Makan'));
insert into public.extractions (id, doc_type, model, raw_json) values
  ('ae000000-0000-0000-0000-000000000001', 'bca_transfer', 'test-model', '{"total": 250000}');

-- ---------------------------------------------------------------------------
-- expense_by_category
-- ---------------------------------------------------------------------------
select is(pg_temp.report(pg_temp.bounds()), null, 'no expenses, no rows');

select pg_temp.spend('2026-12-01 00:00+07', 'Makan', 1000);
select is(pg_temp.report(pg_temp.bounds()), '2/Makan/1000',
  'the first moment of December counts in December, also before the opening balance');

select pg_temp.spend('2026-11-30 23:59:59.999+07', 'Makan', 20);
select is(pg_temp.report(pg_temp.bounds()), '1/Makan/20,2/Makan/1000',
  'the last moment of November counts in November');

select pg_temp.spend('2026-10-31 23:59+07', 'Makan', 3);
select pg_temp.spend('2027-01-01 00:00+07', 'Makan', 4);
select is(pg_temp.report(pg_temp.bounds()), '1/Makan/20,2/Makan/1000',
  'expenses before the first and from the last bound on are left out');

select public.create_transaction_with_lines(
  p_type => 'expense', p_wallet_id => (select id from public.wallets where name = 'BCA'),
  p_occurred_at => '2026-12-20 10:00+07',
  p_lines => jsonb_build_array(
    jsonb_build_object('category_id', pg_temp.cat('Makan'), 'amount', 500),
    jsonb_build_object('category_id', pg_temp.cat('Kopi'), 'amount', 300),
    jsonb_build_object('category_id', pg_temp.cat('Kopi'), 'amount', 200)));
select is(pg_temp.report(pg_temp.bounds()), '1/Makan/20,2/Kopi/500,2/Makan/1500',
  'a split receipt counts per line; a sub-category stays apart from its parent');

select public.create_transaction_with_lines(
  p_type => 'income', p_wallet_id => (select id from public.wallets where name = 'BCA'),
  p_occurred_at => '2026-12-20 11:00+07',
  p_lines => jsonb_build_array(
    jsonb_build_object('category_id', pg_temp.cat('Gaji'), 'amount', 900000)));
select public.create_transaction_with_lines(
  p_type => 'transfer', p_wallet_id => (select id from public.wallets where name = 'BCA'),
  p_to_wallet_id => (select id from public.wallets where name = 'GoPay'),
  p_occurred_at => '2026-12-20 12:00+07', p_amount => 80000);
select is(pg_temp.report(pg_temp.bounds()), '1/Makan/20,2/Kopi/500,2/Makan/1500',
  'income and transfers do not count');

select public.save_proof_transaction(
  'a9000000-0000-0000-0000-000000000001', 'ae000000-0000-0000-0000-000000000001', 'transfer',
  (select id from public.wallets where name = 'BCA'),
  (select id from public.wallets where name = 'GoPay'),
  null, '2026-12-21 09:00+07', 250000, null, null, null,
  2500, pg_temp.cat('Biaya bank'), '{"total": 250000}');
select is(pg_temp.report(pg_temp.bounds()), '1/Makan/20,2/Biaya bank/2500,2/Kopi/500,2/Makan/1500',
  'the admin fee of a transfer counts in its own category');

select is(
  (select sum(amount)::bigint from public.expense_by_category(pg_temp.bounds()) where period = 2),
  public.expense_total_between('2026-12-01+07', '2027-01-01+07'),
  'the rows of a month add up to expense_total_between');

-- The API turns the JSON body into arguments this way.
select is(
  (select pg_temp.report(body.p_bounds)
     from json_to_record('{"p_bounds": ["2026-10-31T17:00:00.000Z", "2026-11-30T17:00:00.000Z",
       "2026-12-31T17:00:00.000Z"]}') as body(p_bounds timestamptz[])),
  '1/Makan/20,2/Biaya bank/2500,2/Kopi/500,2/Makan/1500',
  'UTC times in a JSON list give the same months');

select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
select is(pg_temp.report(pg_temp.bounds()), '2/Makan/7000', 'B sees only B''s own expenses');

select set_config('role', 'anon', true);
select throws_ok('select * from public.expense_by_category(array[now(), now()])',
  '42501', null, 'without a login the function cannot be called');

-- ---------------------------------------------------------------------------
-- Budgets
-- ---------------------------------------------------------------------------
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');

select throws_ok($$
  insert into public.budgets (category_id, month, amount) values (pg_temp.cat('Kopi'), '2026-12-01', 1000)
$$, 'DS501', null, 'a sub-category cannot have a budget');
select throws_ok($$
  insert into public.budgets (category_id, month, amount) values (pg_temp.cat('Gaji'), '2026-12-01', 1000)
$$, 'DS501', null, 'an income category cannot have a budget');

select lives_ok($$
  insert into public.budgets (category_id, month, amount) values
    (pg_temp.cat('Makan'), '2026-12-01', 100000), (pg_temp.cat('Lama'), '2026-12-01', 50000),
    (pg_temp.cat('Transport'), '2026-12-01', 70000)
$$, 'expense parents can have a budget');

select lives_ok($$
  insert into public.budgets (category_id, month, amount) values (pg_temp.cat('Makan'), '2026-12-01', 120000)
  on conflict (user_id, category_id, month) do update set amount = excluded.amount
$$, 'saving again is an upsert');
select is(pg_temp.budget_of('Makan'), '2026-12-01/120000', 'the new amount replaces the old one');

insert into public.budgets (category_id, month, amount) values (pg_temp.cat('Makan'), '2026-12-01', 999)
  on conflict (user_id, category_id, month) do nothing;
select is(pg_temp.budget_of('Makan'), '2026-12-01/120000', 'copying keeps a budget that exists');

update public.categories set archived = true where name = 'Lama';
select throws_ok($$
  insert into public.budgets (category_id, month, amount) values (pg_temp.cat('Lama'), '2027-01-01', 1000)
$$, 'DS502', null, 'an archived category gets no new budget');
select lives_ok($$
  insert into public.budgets (category_id, month, amount) values (pg_temp.cat('Lama'), '2026-12-01', 60000)
  on conflict (user_id, category_id, month) do update set amount = excluded.amount
$$, 'an existing budget of an archived category can be changed');
select throws_ok($$
  update public.budgets set month = '2027-01-01' where category_id = pg_temp.cat('Lama')
$$, 'DS502', null, 'and cannot be moved to another month');
select is(pg_temp.budget_of('Lama'), '2026-12-01/60000', 'only the amount changed');
select lives_ok($$ delete from public.budgets where category_id = pg_temp.cat('Lama') $$,
  'and can be deleted');

select throws_ok($$ delete from public.categories where name = 'Transport' $$,
  '23503', null, 'a category with a budget cannot be deleted');

select * from finish();
rollback;
