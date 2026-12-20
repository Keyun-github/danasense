-- Phase 3 database tests: create_transaction_with_lines / update_transaction_with_lines.
-- Each case that relies on deferred checks is one string ending in
-- `set constraints all immediate`. Returned ids are kept in custom settings
-- (test.*) so later assertions can read them.
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(51);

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

-- User B: one wallet, one expense category, one transaction.
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
insert into public.wallets (id, name, kind) values
  ('b0000000-0000-0000-0000-00000000000a', 'B Dompet', 'cash');
insert into public.categories (id, name, type) values
  ('b1000000-0000-0000-0000-000000000001', 'B Makan', 'expense');
select set_config('test.b_tx', public.create_transaction_with_lines(
  'expense', 'b0000000-0000-0000-0000-00000000000a', now(),
  '[{"category_id": "b1000000-0000-0000-0000-000000000001", "amount": 7000}]'::jsonb)::text, true);
set constraints all immediate;
set constraints all deferred;

-- User A BCA (primary), GoPay, Lama; expense categories Makan > Kopi,
-- Belanja, Rokok; income Gaji.
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');
insert into public.wallets (id, name, kind) values
  ('a0000000-0000-0000-0000-00000000000a', 'BCA', 'bank'),
  ('a0000000-0000-0000-0000-00000000000b', 'GoPay', 'ewallet'),
  ('a0000000-0000-0000-0000-00000000000c', 'Lama', 'cash');
insert into public.categories (id, parent_id, name, type) values
  ('a1000000-0000-0000-0000-000000000001', null, 'Makan', 'expense'),
  ('a1000000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000001', 'Kopi', 'expense'),
  ('a1000000-0000-0000-0000-000000000003', null, 'Belanja', 'expense'),
  ('a1000000-0000-0000-0000-000000000004', null, 'Rokok', 'expense'),
  ('a1000000-0000-0000-0000-000000000005', null, 'Gaji', 'income');

-- An old transaction on Lama with a Rokok line, made before both are archived.
select set_config('test.old_tx', public.create_transaction_with_lines(
  'expense', 'a0000000-0000-0000-0000-00000000000c', now(),
  '[{"category_id": "a1000000-0000-0000-0000-000000000004", "amount": 20000, "description": "Rokok"}]'::jsonb)::text, true);
set constraints all immediate;
set constraints all deferred;
update public.wallets set archived = true where id = 'a0000000-0000-0000-0000-00000000000c';
update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000004';

-- ---------------------------------------------------------------------------
-- Create: expense, income, transfer
-- ---------------------------------------------------------------------------
select lives_ok($$
  set constraints all deferred;
  select set_config('test.expense_id', public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000a', '2026-12-19 10:00+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000002", "amount": 18000, "description": "Kopi susu"},
      {"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 25000, "description": "Sabun"}]'::jsonb,
    null, null, 'Indomaret', 'Belanja bulanan')::text, true);
  set constraints all immediate
$$, 'create expense with two lines');

select is(
  (select total_amount::text || '/' || source::text || '/' || type::text
     from public.transactions where id = current_setting('test.expense_id')::uuid),
  '43000/manual/expense', 'expense total is the line sum and source is manual');

select is(
  (select string_agg(sort_order || ':' || line_kind || ':' || description || ':' || amount, ',' order by sort_order)
     from public.transaction_lines where transaction_id = current_setting('test.expense_id')::uuid),
  '0:item:Kopi susu:18000,1:item:Sabun:25000', 'lines are stored in order with kind item');

select lives_ok($$
  set constraints all deferred;
  select set_config('test.blank_id', public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000, "description": "  "}]'::jsonb,
    null, null, '', ' ')::text, true);
  set constraints all immediate
$$, 'create with blank description, merchant and note');

select is(
  (select (t.merchant_or_party is null and t.note is null and l.description is null)::text
     from public.transactions t join public.transaction_lines l on l.transaction_id = t.id
    where t.id = current_setting('test.blank_id')::uuid),
  'true', 'blank texts are stored as null');

select lives_ok($$
  set constraints all deferred;
  select set_config('test.trim_id', public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000, "description": " item "}]'::jsonb,
    null, null, ' Toko ', ' catatan ')::text, true);
  set constraints all immediate
$$, 'create with padded texts');

select is(
  (select t.merchant_or_party || '|' || t.note || '|' || l.description
     from public.transactions t join public.transaction_lines l on l.transaction_id = t.id
    where t.id = current_setting('test.trim_id')::uuid),
  'Toko|catatan|item', 'surrounding spaces are trimmed');

select lives_ok($$
  set constraints all deferred;
  select set_config('test.income_id', public.create_transaction_with_lines(
    'income', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000005", "amount": 5000000}]'::jsonb)::text, true);
  set constraints all immediate
$$, 'create income');

select is(
  (select total_amount from public.transactions where id = current_setting('test.income_id')::uuid),
  5000000::bigint, 'income total equals the line');

select lives_ok($$
  set constraints all deferred;
  select set_config('test.transfer_id', public.create_transaction_with_lines(
    'transfer', 'a0000000-0000-0000-0000-00000000000a', now(), '[]'::jsonb,
    'a0000000-0000-0000-0000-00000000000b', 50000)::text, true);
  set constraints all immediate
$$, 'create transfer');

select is(
  (select total_amount::text || '/' || to_wallet_id::text
     from public.transactions where id = current_setting('test.transfer_id')::uuid),
  '50000/a0000000-0000-0000-0000-00000000000b', 'transfer keeps its amount and destination');

-- ---------------------------------------------------------------------------
-- Create: errors
-- ---------------------------------------------------------------------------
select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000a', now(), '[]'::jsonb)
$$, 'DS301', null, 'expense without lines is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 0}]'::jsonb)
$$, 'DS303', null, 'line amount 0 is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"amount": 1000}]'::jsonb)
$$, '22023', null, 'line without category_id is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000.5}]'::jsonb)
$$, '22023', null, 'fractional line amount is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "not-a-uuid", "amount": 1000}]'::jsonb)
$$, '22023', null, 'malformed category_id is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '{"category_id": "a1000000-0000-0000-0000-000000000003"}'::jsonb)
$$, '22023', null, 'lines that are not an array are rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('transfer', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb,
    'a0000000-0000-0000-0000-00000000000b', 1000)
$$, 'DS302', null, 'transfer with lines is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('transfer', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[]'::jsonb, null, 1000)
$$, '22023', null, 'transfer without destination is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('transfer', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[]'::jsonb, 'a0000000-0000-0000-0000-00000000000b', 0)
$$, 'DS303', null, 'transfer amount 0 is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb,
    'a0000000-0000-0000-0000-00000000000b')
$$, '22023', null, 'expense with a destination wallet is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000c', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb)
$$, 'DS101', null, 'expense on an archived wallet is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('transfer', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[]'::jsonb, 'a0000000-0000-0000-0000-00000000000c', 1000)
$$, 'DS101', null, 'transfer to an archived wallet is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000004", "amount": 1000}]'::jsonb)
$$, 'DS202', null, 'line with an archived category is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('income', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000002", "amount": 1000}]'::jsonb)
$$, 'DS203', null, 'income line with an expense category is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'b0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb)
$$, '42501', null, 'another user''s wallet is rejected');

-- ---------------------------------------------------------------------------
-- Update
-- ---------------------------------------------------------------------------
select lives_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.expense_id')::uuid, 'a0000000-0000-0000-0000-00000000000b', '2026-12-18 09:00+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 10000, "description": "Makan siang"},
      {"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 5000}]'::jsonb,
    null, null, 'Warung', 'Diubah');
  set constraints all immediate
$$, 'update expense: new wallet, lines and note');

select is(
  (select wallet_id::text || '/' || total_amount || '/' || type || '/' || merchant_or_party || '/' || note
     from public.transactions where id = current_setting('test.expense_id')::uuid),
  'a0000000-0000-0000-0000-00000000000b/15000/expense/Warung/Diubah',
  'header is replaced, total recomputed, type unchanged');

select is(
  (select string_agg(sort_order || ':' || coalesce(description, '-') || ':' || amount, ',' order by sort_order)
     from public.transaction_lines where transaction_id = current_setting('test.expense_id')::uuid),
  '0:Makan siang:10000,1:-:5000', 'old lines are replaced by the new ones');

select lives_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.transfer_id')::uuid, 'a0000000-0000-0000-0000-00000000000b', now(),
    '[]'::jsonb, 'a0000000-0000-0000-0000-00000000000a', 75000);
  set constraints all immediate
$$, 'update transfer: wallets swapped and amount changed');

select is(
  (select total_amount::text || '/' || to_wallet_id::text
     from public.transactions where id = current_setting('test.transfer_id')::uuid),
  '75000/a0000000-0000-0000-0000-00000000000a', 'transfer amount and destination updated');

select lives_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.old_tx')::uuid, 'a0000000-0000-0000-0000-00000000000c', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000004", "amount": 20000, "description": "Rokok"}]'::jsonb,
    null, null, null, 'Hanya catatan');
  set constraints all immediate
$$, 'edit keeps an archived wallet and category');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.trim_id')::uuid, 'a0000000-0000-0000-0000-00000000000c', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb)
$$, 'DS101', null, 'update cannot move a transaction to an archived wallet');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.trim_id')::uuid, 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000004", "amount": 1000}]'::jsonb)
$$, 'DS202', null, 'update cannot add an archived category it never had');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.trim_id')::uuid, 'a0000000-0000-0000-0000-00000000000a', now(),
    '[]'::jsonb)
$$, 'DS301', null, 'update with no lines is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.trim_id')::uuid, 'a0000000-0000-0000-0000-00000000000a', now(),
    '{"category_id": "a1000000-0000-0000-0000-000000000003"}'::jsonb)
$$, '22023', null, 'update with lines that are not an array is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.trim_id')::uuid, 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 0}]'::jsonb)
$$, 'DS303', null, 'update with line amount 0 is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.trim_id')::uuid, 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "not-a-uuid", "amount": 1000}]'::jsonb)
$$, '22023', null, 'update with a malformed category_id is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.transfer_id')::uuid, 'a0000000-0000-0000-0000-00000000000b', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb,
    'a0000000-0000-0000-0000-00000000000a', 1000)
$$, 'DS302', null, 'update of a transfer with lines is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.trim_id')::uuid, 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb,
    'a0000000-0000-0000-0000-00000000000b')
$$, '22023', null, 'update of an expense with a destination wallet is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    gen_random_uuid(), 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb)
$$, 'P0002', null, 'update of a missing transaction is rejected');

select throws_ok($$
  set constraints all deferred;
  select public.update_transaction_with_lines(
    current_setting('test.b_tx')::uuid, 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb)
$$, 'P0002', null, 'update of another user''s transaction is rejected');

select throws_ok($$
  delete from public.wallets where id = 'a0000000-0000-0000-0000-00000000000c'
$$, '23503', null, 'a used wallet cannot be deleted');

-- ---------------------------------------------------------------------------
-- Repeating a create with the same p_id (a retry after a lost reply)
-- ---------------------------------------------------------------------------
set constraints all deferred;
select is(public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000002", "amount": 10000}]'::jsonb,
    p_id => 'a2000000-0000-0000-0000-000000000001'),
  'a2000000-0000-0000-0000-000000000001'::uuid, 'create uses the given id');
set constraints all immediate;
set constraints all deferred;

select is(public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000002", "amount": 10000}]'::jsonb,
    p_id => 'a2000000-0000-0000-0000-000000000001'),
  'a2000000-0000-0000-0000-000000000001'::uuid, 'repeating the create returns the same id');
set constraints all immediate;
set constraints all deferred;

select is(
  (select count(distinct t.id) || '/' || count(l.id)
     from public.transactions t
     join public.transaction_lines l on l.transaction_id = t.id
    where t.id = 'a2000000-0000-0000-0000-000000000001'),
  '1/1', 'repeating the create leaves one transaction with one line');

select public.create_transaction_with_lines(
  'expense', 'a0000000-0000-0000-0000-00000000000b', now(),
  '[{"category_id": "a1000000-0000-0000-0000-000000000002", "amount": 12000}]'::jsonb,
  p_id => 'a2000000-0000-0000-0000-000000000001');
set constraints all immediate;
set constraints all deferred;
select is(
  (select total_amount || '/' || wallet_id from public.transactions
    where id = 'a2000000-0000-0000-0000-000000000001'),
  '12000/a0000000-0000-0000-0000-00000000000b',
  'repeating the create with other values keeps the latest ones');

select throws_ok($$
  select public.create_transaction_with_lines(
    'income', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000005", "amount": 12000}]'::jsonb,
    p_id => 'a2000000-0000-0000-0000-000000000001')
$$, 'DS304', null, 'repeating the create as another type is rejected');

select throws_ok($$
  select public.create_transaction_with_lines(
    'expense', 'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000002", "amount": 1000}]'::jsonb,
    p_id => current_setting('test.b_tx')::uuid)
$$, '23505', null, 'an id that belongs to another user is rejected');

select ok(
  (select count(*) = 1 and not bool_or(has_function_privilege('anon', p.oid, 'execute'))
     from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.proname = 'create_transaction_with_lines'),
  'there is one create function, and anon cannot call it');

-- ---------------------------------------------------------------------------
-- Owner checks as user B
-- ---------------------------------------------------------------------------
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');

select throws_ok($$
  set constraints all deferred;
  select public.create_transaction_with_lines('expense', 'b0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 1000}]'::jsonb)
$$, '42501', null, 'another user''s category is rejected');

select * from finish();
rollback;
