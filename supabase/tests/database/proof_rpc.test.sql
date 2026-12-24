-- Phase 5 database tests: save_proof_transaction, admin fees and user_settings.
-- Each case that relies on deferred checks is one string ending in
-- `set constraints all immediate`.
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(46);

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create function pg_temp.login_as(p_user uuid) returns void language sql as $$
  set constraints all deferred;
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  select set_config('role', 'authenticated', true);
$$;

-- Ids by number: transactions, scans.
create function pg_temp.tx(n int) returns uuid language sql immutable as $$
  select ('a9000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid;
$$;
create function pg_temp.scan(n int) returns uuid language sql immutable as $$
  select ('ae000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid;
$$;

-- User A's rows by name.
create function pg_temp.wallet(p_name text) returns uuid language sql stable as $$
  select id from public.wallets where name = p_name;
$$;
create function pg_temp.cat(p_name text) returns uuid language sql stable as $$
  select id from public.categories where name = p_name;
$$;

-- An expense of 250000 from BCA without a fee, unless told otherwise.
create function pg_temp.save(
  p_id uuid,
  p_scan uuid,
  p_type public.transaction_type default 'expense',
  p_to uuid default null,
  p_amount bigint default 250000,
  p_party text default 'Budi Santoso',
  p_reference text default null,
  p_fee bigint default 0,
  p_fee_category uuid default null,
  p_final jsonb default '{"total": 250000}'
) returns uuid language sql as $$
  set constraints all deferred; -- as at the start of every request
  select public.save_proof_transaction(
    p_id, p_scan, p_type, pg_temp.wallet('BCA'), p_to,
    case when p_type = 'expense' then pg_temp.cat('Makan') end,
    '2026-12-23 12:40+07', p_amount, p_party, null, p_reference,
    p_fee, p_fee_category, p_final);
$$;

create function pg_temp.error_of(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  return 'none';
exception when others then
  return sqlstate;
end;
$$;

create function pg_temp.balance_of(p_name text) returns bigint language sql stable as $$
  select balance from public.v_wallet_balances where name = p_name;
$$;

-- ---------------------------------------------------------------------------
-- Fixtures
-- ---------------------------------------------------------------------------
insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'a@example.test'),
  ('bbbbbbbb-0000-0000-0000-000000000001', 'b@example.test');

-- User B: a proof that is not saved yet, a category and a transaction.
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
insert into public.wallets (id, name, kind) values
  ('b0000000-0000-0000-0000-00000000000a', 'BCA', 'bank');
insert into public.categories (id, name, type) values
  ('b1000000-0000-0000-0000-000000000001', 'Makan', 'expense');
insert into public.extractions (id, doc_type, model, raw_json) values
  ('be000000-0000-0000-0000-000000000001', 'bca_transfer', 'test-model', '{"total": 250000}');
select public.create_transaction_with_lines(
  p_type => 'expense', p_wallet_id => 'b0000000-0000-0000-0000-00000000000a',
  p_occurred_at => '2026-12-23 10:00+07',
  p_lines => '[{"category_id": "b1000000-0000-0000-0000-000000000001", "amount": 5000}]',
  p_id => 'b9000000-0000-0000-0000-000000000001');
set constraints all immediate;

-- User A: BCA and GoPay; Rokok is archived. Scan 3 is QRIS, scan 4 a receipt,
-- the others are BCA proofs. Scan 6 is only used for saves that must fail.
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');
insert into public.wallets (name, kind, opening_balance, opening_balance_at) values
  ('BCA', 'bank', 1000000, '2026-12-01'),
  ('GoPay', 'ewallet', 0, '2026-12-01');
insert into public.categories (name, type) values
  ('Makan', 'expense'), ('Biaya bank', 'expense'), ('Denda', 'expense'),
  ('Kosong', 'expense'), ('Rokok', 'expense');
update public.categories set archived = true where name = 'Rokok';
insert into public.extractions (id, doc_type, model, raw_json)
select pg_temp.scan(n),
       case n when 3 then 'qris_payment' when 4 then 'receipt' else 'bca_transfer' end,
       'test-model', '{"total": 250000}'
  from generate_series(1, 8) n;

-- ---------------------------------------------------------------------------
-- An expense with an admin fee
-- ---------------------------------------------------------------------------
select lives_ok($$
  select pg_temp.save(pg_temp.tx(1), pg_temp.scan(1), p_party => ' Budi Santoso ',
    p_reference => '2612 2312 40', p_fee => 2500, p_fee_category => pg_temp.cat('Biaya bank'));
  set constraints all immediate
$$, 'saves a proof as an expense with a fee');

select is(
  (select concat_ws('/', type, source, total_amount, merchant_or_party, reference_no,
     extraction_id = pg_temp.scan(1), coalesce(related_transaction_id::text, 'not related'))
     from public.transactions where id = pg_temp.tx(1)),
  'expense/bca_transfer/250000/Budi Santoso/2612231240/t/not related',
  'the expense knows its scan and its number without spaces');

select is(
  (select string_agg(concat_ws('/', c.name, l.amount), ',')
     from public.transaction_lines l join public.categories c on c.id = l.category_id
    where l.transaction_id = pg_temp.tx(1)),
  'Makan/250000', 'the expense has one line');

select is(
  (select concat_ws('/', fee.type, fee.source, fee.total_amount, fee.merchant_or_party,
     coalesce(fee.reference_no, 'no number'), fee.extraction_id = main.extraction_id,
     fee.wallet_id = main.wallet_id, fee.occurred_at = main.occurred_at)
     from public.transactions fee join public.transactions main on main.id = fee.related_transaction_id
    where main.id = pg_temp.tx(1)),
  'expense/bca_transfer/2500/Biaya admin transfer/no number/t/t/t',
  'the fee is an expense of its own that points to the transfer');

select is(
  (select string_agg(concat_ws('/', c.name, l.amount), ',')
     from public.transaction_lines l
     join public.categories c on c.id = l.category_id
     join public.transactions fee on fee.id = l.transaction_id
    where fee.related_transaction_id = pg_temp.tx(1)),
  'Biaya bank/2500', 'the fee has one line');

select is(
  (select admin_fee_category_id from public.user_settings),
  pg_temp.cat('Biaya bank'), 'the category of the fee is remembered');

select is(
  (select concat_ws('|', status, final_json, raw_json)
     from public.extractions where id = pg_temp.scan(1)),
  'saved|{"total": 250000}|{"total": 250000}', 'the scan is saved with the final values');

select is(pg_temp.balance_of('BCA'), 747500::bigint, 'the amount and the fee leave the wallet');

-- ---------------------------------------------------------------------------
-- Saving again with the same id, after other choices
-- ---------------------------------------------------------------------------
select lives_ok($$
  select pg_temp.save(pg_temp.tx(1), pg_temp.scan(1), 'transfer', pg_temp.wallet('GoPay'),
    p_reference => '2612 2312 40');
  set constraints all immediate
$$, 'the same proof becomes a transfer without a fee');

select is(
  (select string_agg(concat_ws('/', t.type, w.name,
     (select count(*) from public.transaction_lines l where l.transaction_id = t.id)), ' ')
     from public.transactions t left join public.wallets w on w.id = t.to_wallet_id
    where t.extraction_id = pg_temp.scan(1)),
  'transfer/GoPay/0', 'only the transfer is left: no expense, no fee');

select is(
  concat_ws('/', pg_temp.balance_of('BCA'), pg_temp.balance_of('GoPay')),
  '750000/250000', 'the balances follow');

select lives_ok($$
  select pg_temp.save(pg_temp.tx(1), pg_temp.scan(1), p_reference => '2612 2312 40',
    p_fee => 3000, p_fee_category => pg_temp.cat('Denda'));
  set constraints all immediate
$$, 'and an expense again, with another fee');

select is(
  (select concat_ws('/', count(*), max(fee.total_amount), max(c.name))
     from public.transactions fee
     cross join public.user_settings s join public.categories c on c.id = s.admin_fee_category_id
    where fee.related_transaction_id = pg_temp.tx(1)),
  '1/3000/Denda', 'there is one fee, and its category is the new fixed one');

-- ---------------------------------------------------------------------------
-- QRIS
-- ---------------------------------------------------------------------------
select lives_ok($$
  select pg_temp.save(pg_temp.tx(3), pg_temp.scan(3), p_amount => 35000,
    p_party => 'Kopi Tuku', p_reference => 'QR1');
  set constraints all immediate
$$, 'saves a QRIS proof');

select is(
  (select concat_ws('/', t.type, t.source, t.total_amount, t.reference_no, c.name)
     from public.transactions t
     cross join public.user_settings s join public.categories c on c.id = s.admin_fee_category_id
    where t.id = pg_temp.tx(3)),
  'expense/qris/35000/QR1/Denda', 'without a fee the fixed category stays');

-- ---------------------------------------------------------------------------
-- The same proof twice
-- ---------------------------------------------------------------------------
select throws_ok($$
  select pg_temp.save(pg_temp.tx(2), pg_temp.scan(2), p_reference => 'QR1')
$$, '23505', null, 'a number of the other kind of proof is refused');

select throws_ok($$
  select pg_temp.save(pg_temp.tx(2), pg_temp.scan(2), p_reference => '26122312 40')
$$, '23505', null, 'the same number with other spaces is refused');

select is(
  (select concat_ws('/', e.status, coalesce(e.final_json::text, 'empty'),
     (select count(*) from public.transactions t where t.extraction_id = e.id))
     from public.extractions e where e.id = pg_temp.scan(2)),
  'draft/empty/0', 'a refused proof leaves nothing behind');

select lives_ok($$
  select pg_temp.save(pg_temp.tx(2), pg_temp.scan(2), p_reference => ' ');
  select pg_temp.save(pg_temp.tx(5), pg_temp.scan(5), p_reference => null);
  set constraints all immediate
$$, 'proofs without a number do not get in each other''s way');

select throws_ok($$
  select pg_temp.save(pg_temp.tx(6), pg_temp.scan(1))
$$, '23505', null, 'a proof cannot be recorded a second time under another id');

set constraints all deferred;
select public.create_transaction_with_lines(
  p_type => 'expense', p_wallet_id => pg_temp.wallet('BCA'), p_occurred_at => '2026-12-23 09:00+07',
  p_lines => jsonb_build_array(jsonb_build_object('category_id', pg_temp.cat('Makan'), 'amount', 5000)),
  p_id => pg_temp.tx(9));
set constraints all immediate;

select is(
  pg_temp.error_of('select pg_temp.save(pg_temp.tx(9), pg_temp.scan(6))') || '/' ||
  (select concat_ws('/', source, total_amount) from public.transactions where id = pg_temp.tx(9)),
  '23505/manual/5000', 'a manual transaction is not overwritten');

-- ---------------------------------------------------------------------------
-- Errors
-- ---------------------------------------------------------------------------
select throws_ok($$ select pg_temp.save(pg_temp.tx(6), pg_temp.scan(99)) $$,
  'P0002', null, 'a scan that does not exist is rejected');

select throws_ok($$
  select pg_temp.save(pg_temp.tx(6), 'be000000-0000-0000-0000-000000000001')
$$, 'P0002', null, 'another user''s scan is rejected');

select throws_ok($$ select pg_temp.save(pg_temp.tx(6), pg_temp.scan(4)) $$,
  '22023', null, 'a receipt is not a proof');

select throws_ok($$
  select pg_temp.save(pg_temp.tx(3), pg_temp.scan(3), 'transfer', pg_temp.wallet('GoPay'))
$$, '22023', null, 'a QRIS payment is never a transfer');

select throws_ok($$
  select pg_temp.save(pg_temp.tx(3), pg_temp.scan(3), p_fee => 2500,
    p_fee_category => pg_temp.cat('Denda'))
$$, '22023', null, 'a QRIS payment has no fee');

select throws_ok($$
  select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), 'transfer', pg_temp.wallet('GoPay'),
    p_fee => 2500)
$$, '22023', null, 'a fee needs a category');

select is(
  (select concat_ws('/', e.status, (select count(*) from public.transactions t where t.id = pg_temp.tx(6)))
     from public.extractions e where e.id = pg_temp.scan(6)),
  'draft/0', 'then the transfer is not recorded either');

select throws_ok($$
  select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), p_fee => 2500,
    p_fee_category => pg_temp.cat('Rokok'))
$$, 'DS202', null, 'an archived category is rejected for the fee');

select throws_ok($$ select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), 'transfer') $$,
  '22023', null, 'a transfer needs a destination');

select throws_ok($$
  select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), 'transfer', pg_temp.wallet('BCA'))
$$, '23514', null, 'a transfer needs another wallet');

select throws_ok($$ select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), p_amount => 0) $$,
  'DS303', null, 'an amount of zero is rejected');

select is(
  pg_temp.error_of('select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), p_fee => -1)') || '/' ||
  pg_temp.error_of('select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), p_fee => null)'),
  '22023/22023', 'the fee must be 0 or more');

select throws_ok($$ select pg_temp.save(null, pg_temp.scan(6)) $$,
  '22023', null, 'an id is required, or saving again could record it twice');

select is(
  pg_temp.error_of('select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), p_final => null)') || '/' ||
  pg_temp.error_of('select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), p_final => ''[]'')'),
  '22023/22023', 'the final values must be an object');

select throws_ok($$ select pg_temp.save(pg_temp.tx(6), pg_temp.scan(6), 'income') $$,
  '22023', null, 'money received is recorded by hand (decision D8)');

-- ---------------------------------------------------------------------------
-- Deleting
-- ---------------------------------------------------------------------------
select pg_temp.save(pg_temp.tx(7), pg_temp.scan(7), p_reference => 'R7', p_fee => 2500,
  p_fee_category => pg_temp.cat('Denda'));
set constraints all immediate;
delete from public.transactions where related_transaction_id = pg_temp.tx(7);
select is(
  (select count(*) from public.transactions where extraction_id = pg_temp.scan(7)),
  1::bigint, 'deleting a fee keeps its transfer');

select pg_temp.save(pg_temp.tx(7), pg_temp.scan(7), p_reference => 'R7', p_fee => 2500,
  p_fee_category => pg_temp.cat('Denda'));
set constraints all immediate;
create temporary table fee_7 as
  select id from public.transactions where related_transaction_id = pg_temp.tx(7);
delete from public.transactions where id = pg_temp.tx(7);
select is(
  concat_ws('/', (select count(*) from fee_7),
    (select count(*) from public.transactions where extraction_id = pg_temp.scan(7)),
    (select count(*) from public.transaction_lines
      where transaction_id = pg_temp.tx(7) or transaction_id in (select id from fee_7))),
  '1/0/0', 'deleting a transfer deletes its fee, and the lines of both');

select lives_ok($$
  select pg_temp.save(pg_temp.tx(8), pg_temp.scan(8), p_reference => 'R7');
  set constraints all immediate
$$, 'after that the proof can be scanned and saved again');

-- ---------------------------------------------------------------------------
-- Other users
-- ---------------------------------------------------------------------------
select throws_ok($$
  update public.transactions set related_transaction_id = 'b9000000-0000-0000-0000-000000000001'
   where id = pg_temp.tx(8)
$$, '42501', null, 'a fee cannot point to another user''s transaction');

select throws_ok($$
  update public.user_settings set admin_fee_category_id = 'b1000000-0000-0000-0000-000000000001'
$$, '42501', null, 'another user''s category cannot be the fixed one');

select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
select is((select count(*) from public.user_settings), 0::bigint,
  'another user does not see the settings');

select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');
update public.user_settings set admin_fee_category_id = pg_temp.cat('Kosong');
delete from public.categories where name = 'Kosong';
select is(
  (select concat_ws('/', count(*), count(admin_fee_category_id)) from public.user_settings),
  '1/0', 'deleting the fixed category only empties the setting');

select ok(
  not has_function_privilege('anon',
    'public.save_proof_transaction(uuid,uuid,public.transaction_type,uuid,uuid,uuid,timestamptz,'
    'bigint,text,text,text,bigint,uuid,jsonb)', 'execute'),
  'someone who is not signed in cannot save');

select ok(
  not has_table_privilege('anon', 'public.user_settings', 'select'),
  'someone who is not signed in cannot read settings');

select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000001');
select is(
  (select concat_ws('/', status, coalesce(final_json::text, 'empty'))
     from public.extractions where id = 'be000000-0000-0000-0000-000000000001'),
  'draft/empty', 'the other user''s scan is untouched');

select * from finish();
rollback;
