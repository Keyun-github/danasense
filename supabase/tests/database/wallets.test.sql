-- Phase 3 database tests: wallets (primary wallet, opening balance date, gate).
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(30);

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

-- ---------------------------------------------------------------------------
-- User A: gate, default primary, opening balance date
-- ---------------------------------------------------------------------------
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');

select ok(not public.has_active_wallet(), 'A has no active wallet before creating one');

insert into public.wallets (id, name, kind)
values ('a0000000-0000-0000-0000-00000000000a', 'BCA', 'bank');

select ok(public.has_active_wallet(), 'A has an active wallet after inserting BCA');

insert into public.wallets (id, name, kind)
values ('a0000000-0000-0000-0000-00000000000b', 'GoPay', 'ewallet');

select ok((select is_primary from public.wallets where name = 'BCA'),
  'the first active wallet becomes primary');
select ok(not (select is_primary from public.wallets where name = 'GoPay'),
  'the second wallet is not primary');

select is((select opening_balance_at from public.wallets where name = 'BCA'), now(),
  'opening_balance_at defaults to now()');

insert into public.wallets (id, name, kind, opening_balance_at)
values ('a0000000-0000-0000-0000-00000000000c', 'Tunai', 'cash', '2026-01-01 00:00:00+00');

select is((select opening_balance_at from public.wallets where name = 'Tunai'),
  '2026-01-01 00:00:00+00'::timestamptz,
  'an explicit opening_balance_at is kept');

-- ---------------------------------------------------------------------------
-- set_primary_wallet and guards
-- ---------------------------------------------------------------------------
select lives_ok(
  $$select public.set_primary_wallet('a0000000-0000-0000-0000-00000000000b')$$,
  'set_primary_wallet(GoPay) works');
select ok((select is_primary from public.wallets where name = 'GoPay'),
  'GoPay is primary after set_primary_wallet');
select ok(not (select is_primary from public.wallets where name = 'BCA'),
  'BCA is no longer primary');
select is((select count(*)::int from public.wallets where is_primary), 1,
  'exactly one primary wallet per user');

select throws_ok(
  $$update public.wallets set archived = true where id = 'a0000000-0000-0000-0000-00000000000b'$$,
  'DS102', null, 'archiving the primary wallet is rejected');
select throws_ok(
  $$update public.wallets set archived = true, is_primary = false
     where id = 'a0000000-0000-0000-0000-00000000000b'$$,
  'DS102', null, 'archiving the primary wallet while clearing its flag is rejected');
select throws_ok(
  $$delete from public.wallets where id = 'a0000000-0000-0000-0000-00000000000b'$$,
  'DS102', null, 'deleting the primary wallet is rejected');

select lives_ok(
  $$update public.wallets set archived = true where id = 'a0000000-0000-0000-0000-00000000000a'$$,
  'archiving a non-primary wallet works');
select throws_ok(
  $$select public.set_primary_wallet('a0000000-0000-0000-0000-00000000000a')$$,
  'DS102', null, 'an archived wallet cannot be made primary');
select ok((select is_primary from public.wallets where name = 'GoPay'),
  'GoPay is still primary after the failed set_primary_wallet (rolled back)');

select throws_ok(
  $$set constraints all deferred;
    update public.wallets set is_primary = false where is_primary;
    set constraints all immediate$$,
  'DS103', null, 'clearing the primary directly is rejected at commit');
select throws_ok(
  $$set constraints all deferred;
    update public.wallets set is_primary = false where is_primary;
    update public.wallets set archived = true;
    set constraints all immediate$$,
  'DS103', null, 'clearing the primary and then archiving every wallet is rejected at commit');
select lives_ok(
  $$set constraints all deferred;
    select public.set_primary_wallet('a0000000-0000-0000-0000-00000000000c');
    set constraints all immediate;
    set constraints all deferred;
    select public.set_primary_wallet('a0000000-0000-0000-0000-00000000000b');
    set constraints all immediate$$,
  'set_primary_wallet commits with exactly one primary');
set constraints all deferred; -- a lives_ok that ends immediate leaves the session immediate
select ok(not (select prosecdef from pg_proc where oid = 'public.wallets_default_primary()'::regprocedure),
  'wallets_default_primary is security invoker');

select throws_ok(
  $$update public.wallets set is_primary = true where id = 'a0000000-0000-0000-0000-00000000000c'$$,
  '23505', null, 'a second primary wallet violates the unique index');
select throws_ok(
  $$insert into public.wallets (name, kind, archived, is_primary)
    values ('Lama A', 'cash', true, true)$$,
  'DS102', null, 'inserting an archived primary wallet is rejected');

-- ---------------------------------------------------------------------------
-- User B: primary is per user, archived wallets do not open the gate
-- ---------------------------------------------------------------------------
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000002');

select ok(not public.has_active_wallet(), 'A''s wallets do not count for B''s gate');

insert into public.wallets (id, name, kind, archived)
values ('b0000000-0000-0000-0000-00000000000a', 'Lama', 'cash', true);

select ok(not (select is_primary from public.wallets where name = 'Lama')
  and not public.has_active_wallet(),
  'an archived first wallet is not primary and the gate stays closed');

select throws_ok(
  $$set constraints all deferred;
    set constraints all immediate$$,
  'DS103', null, 'committing B with only an archived wallet is rejected');

insert into public.wallets (id, name, kind)
values ('b0000000-0000-0000-0000-00000000000b', 'Dana', 'ewallet');

select ok((select is_primary from public.wallets where name = 'Dana'),
  'B''s first active wallet becomes B''s primary');

select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');
select ok((select is_primary from public.wallets where name = 'GoPay'),
  'A keeps GoPay as primary (primary is per user)');

-- ---------------------------------------------------------------------------
-- set_primary_wallet ownership
-- ---------------------------------------------------------------------------
select throws_ok(
  $$select public.set_primary_wallet('b0000000-0000-0000-0000-00000000000b')$$,
  'P0002', null, 'A cannot make B''s wallet primary');
select throws_ok(
  $$select public.set_primary_wallet(gen_random_uuid())$$,
  'P0002', null, 'a random wallet id is rejected');

select pg_temp.logout();
select lives_ok(
  $$set constraints all deferred;
    update public.wallets set is_primary = false where is_primary;
    set constraints all immediate$$,
  'without a JWT (admin) clearing the primary is allowed');
select * from finish();
rollback;
