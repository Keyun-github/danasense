-- Phase 4 database tests: save_receipt_transaction and extractions.final_json.
-- Each case that relies on deferred checks is one string ending in
-- `set constraints all immediate`.
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(25);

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

-- User B: one scan that is not saved yet.
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
insert into public.extractions (id, doc_type, model, raw_json) values
  ('be000000-0000-0000-0000-000000000001', 'receipt', 'test-model', '{"total": 92000}');

-- User A: BCA; Makan, Belanja and the archived Rokok; two scans.
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');
insert into public.wallets (id, name, kind) values
  ('a0000000-0000-0000-0000-00000000000a', 'BCA', 'bank');
insert into public.categories (id, name, type) values
  ('a1000000-0000-0000-0000-000000000001', 'Makan', 'expense'),
  ('a1000000-0000-0000-0000-000000000003', 'Belanja', 'expense'),
  ('a1000000-0000-0000-0000-000000000004', 'Rokok', 'expense');
update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000004';
insert into public.extractions (id, doc_type, model, raw_json) values
  ('ae000000-0000-0000-0000-000000000001', 'receipt', 'test-model', '{"total": 92000}'),
  ('ae000000-0000-0000-0000-000000000002', 'receipt', 'test-model', '{"total": 92000}');

-- ---------------------------------------------------------------------------
-- Saving
-- ---------------------------------------------------------------------------
select lives_ok($$
  set constraints all deferred;
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000001', 'ae000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-00000000000a', '2026-12-23 12:40+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 56646, "description": "Nasi ayam"},
      {"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 36254, "description": "Shampo"}]',
    ' Warung Sari ', null, '{"total": 92900, "accepted_difference": 900}');
  set constraints all immediate
$$, 'saves a receipt');

select is(
  (select concat_ws('/', type, source, total_amount, merchant_or_party, extraction_id)
     from public.transactions where id = 'a9000000-0000-0000-0000-000000000001'),
  'expense/receipt/92900/Warung Sari/ae000000-0000-0000-0000-000000000001',
  'the transaction is an expense that knows its scan');

select is(
  (select reference_no from public.transactions where id = 'a9000000-0000-0000-0000-000000000001'),
  null, 'the receipt number is not stored on the transaction');

select is(
  (select string_agg(description || ':' || amount, ',' order by sort_order)
     from public.transaction_lines where transaction_id = 'a9000000-0000-0000-0000-000000000001'),
  'Nasi ayam:56646,Shampo:36254', 'lines keep their order, name and amount');

select is(
  (select count(*) from public.transaction_lines
    where transaction_id = 'a9000000-0000-0000-0000-000000000001'
      and (qty is not null or unit_price is not null or line_kind <> 'item')),
  0::bigint, 'lines are plain items, so the edit form loses nothing');

select is(
  (select concat_ws('/', status, final_json ->> 'accepted_difference', raw_json ->> 'total')
     from public.extractions where id = 'ae000000-0000-0000-0000-000000000001'),
  'saved/900/92000', 'the scan is saved with the final values, next to what the AI read');

-- ---------------------------------------------------------------------------
-- Saving again with the same id
-- ---------------------------------------------------------------------------
select lives_ok($$
  set constraints all deferred;
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000001', 'ae000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-00000000000a', '2026-12-23 12:40+07',
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 90000, "description": "Nasi ayam"}]',
    'Warung Sari', null, '{"total": 90000, "accepted_difference": 0}');
  set constraints all immediate
$$, 'saving again changes the same transaction');

select is(
  (select concat_ws('/', count(*), max(total_amount), max(source::text))
     from public.transactions where extraction_id = 'ae000000-0000-0000-0000-000000000001'),
  '1/90000/receipt', 'there is still one transaction, with the new amount');

select is(
  (select final_json ->> 'total' from public.extractions
    where id = 'ae000000-0000-0000-0000-000000000001'),
  '90000', 'the scan has the latest final values');

set constraints all deferred;
select public.update_transaction_with_lines(
  'a9000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-00000000000a',
  '2026-12-23 12:40+07',
  '[{"category_id": "a1000000-0000-0000-0000-000000000003", "amount": 91000, "description": "Nasi ayam"}]');
set constraints all immediate;
set constraints all deferred;

select is(
  (select concat_ws('/', total_amount, source, extraction_id)
     from public.transactions where id = 'a9000000-0000-0000-0000-000000000001'),
  '91000/receipt/ae000000-0000-0000-0000-000000000001',
  'the edit form keeps where the transaction came from');

-- ---------------------------------------------------------------------------
-- Errors
-- ---------------------------------------------------------------------------
select public.create_transaction_with_lines(
  p_type => 'expense', p_wallet_id => 'a0000000-0000-0000-0000-00000000000a',
  p_occurred_at => now(),
  p_lines => '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 5000}]',
  p_id => 'a9000000-0000-0000-0000-00000000000f');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000009', 'ae000000-0000-0000-0000-000000000099',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null, '{}')
$$, 'P0002', null, 'a scan that does not exist is rejected');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000009', 'be000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null, '{}')
$$, 'P0002', null, 'another user''s scan is rejected');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000002', 'ae000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000004", "amount": 1000}]', null, null, '{}')
$$, 'DS202', null, 'an archived category is rejected');

select is(
  (select concat_ws('/', e.status, coalesce(e.final_json::text, 'empty'),
     (select count(*) from public.transactions where id = 'a9000000-0000-0000-0000-000000000002'))
     from public.extractions e where e.id = 'ae000000-0000-0000-0000-000000000002'),
  'draft/empty/0', 'a rejected save leaves nothing behind');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000002', 'ae000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null, null)
$$, '22023', null, 'the final values are required');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000002', 'ae000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null, '[]')
$$, '22023', null, 'the final values must be an object');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000002', 'ae000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null,
    '{"total": 1001}')
$$, 'DS301', null, 'lines that do not add up to what was paid are rejected');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000002', 'ae000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null, '{}')
$$, 'DS301', null, 'the amount paid is required');

-- One receipt, one transaction.
select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000003', 'ae000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null,
    '{"total": 1000}')
$$, '23505', null, 'a scan cannot be recorded a second time under another id');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-000000000001', 'ae000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null,
    '{"total": 1000}')
$$, '23505', null, 'the transaction of another scan is not overwritten');

select throws_ok($$
  select public.save_receipt_transaction(
    'a9000000-0000-0000-0000-00000000000f', 'ae000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null,
    '{"total": 1000}')
$$, '23505', null, 'a manual transaction is not overwritten');

select is(
  (select string_agg(concat_ws('/', total_amount, source, extraction_id), ' ' order by id)
     from public.transactions),
  '91000/receipt/ae000000-0000-0000-0000-000000000001 5000/manual',
  'both transactions are as they were');

select throws_ok($$
  select public.save_receipt_transaction(
    null, 'ae000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-00000000000a', now(),
    '[{"category_id": "a1000000-0000-0000-0000-000000000001", "amount": 1000}]', null, null, '{}')
$$, '22023', null, 'an id is required, or saving again could record it twice');

select ok(
  not has_function_privilege('anon',
    'public.save_receipt_transaction(uuid,uuid,uuid,timestamptz,jsonb,text,text,jsonb)', 'execute'),
  'someone who is not signed in cannot call it');

select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
select is(
  (select concat_ws('/', status, coalesce(final_json::text, 'empty'))
     from public.extractions where id = 'be000000-0000-0000-0000-000000000001'),
  'draft/empty', 'the other user''s scan is untouched');

select * from finish();
rollback;
