-- Phase 3 database tests: categories (last expense category, archive cascade, type changes).
-- Run with:  supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(24);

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

-- User A: expense parent Makan with subs Kopi and Jajan, income Gaji, one wallet,
-- one expense (Kopi line) and one income (Gaji line).
select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');

insert into public.wallets (id, name, kind)
values ('a0000000-0000-0000-0000-00000000000a', 'BCA', 'bank');

insert into public.categories (id, name, type)
values ('a1000000-0000-0000-0000-000000000001', 'Makan', 'expense');
insert into public.categories (id, parent_id, name, type) values
  ('a1000000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000001', 'Kopi', 'expense'),
  ('a1000000-0000-0000-0000-000000000003', 'a1000000-0000-0000-0000-000000000001', 'Jajan', 'expense');
insert into public.categories (id, name, type)
values ('a1000000-0000-0000-0000-000000000004', 'Gaji', 'income');

insert into public.transactions (id, type, wallet_id, occurred_at, total_amount, source)
values ('a3000000-0000-0000-0000-000000000001', 'expense',
        'a0000000-0000-0000-0000-00000000000a', now(), 25000, 'manual'),
       ('a3000000-0000-0000-0000-000000000002', 'income',
        'a0000000-0000-0000-0000-00000000000a', now(), 5000000, 'manual');
insert into public.transaction_lines (transaction_id, category_id, description, amount) values
  ('a3000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000002', 'Es kopi', 25000),
  ('a3000000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000004', 'Gaji', 5000000);

-- ---------------------------------------------------------------------------
-- Archiving the last expense parent (with its subs) fails as a whole
-- ---------------------------------------------------------------------------
select throws_ok(
  $$update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000001'$$,
  'DS201', null, 'archiving the last expense parent with its subs is rejected');
select is((select count(*)::int from public.categories
            where name in ('Makan', 'Kopi', 'Jajan') and archived), 0,
  'Makan, Kopi and Jajan are all still active after the failed archive');

-- ---------------------------------------------------------------------------
-- Cascade and restore
-- ---------------------------------------------------------------------------
insert into public.categories (id, name, type)
values ('a1000000-0000-0000-0000-000000000005', 'Transport', 'expense');

select lives_ok(
  $$update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000001'$$,
  'archiving Makan works while Transport is active');
select is((select count(*)::int from public.categories
            where name in ('Kopi', 'Jajan') and archived), 2,
  'Kopi and Jajan are archived by the cascade');
select ok(not (select archived from public.categories where name = 'Gaji'),
  'the cascade leaves Gaji untouched');

select lives_ok(
  $$update public.categories set archived = false where id = 'a1000000-0000-0000-0000-000000000001'$$,
  'restoring Makan works');
select ok((select archived from public.categories where name = 'Kopi'),
  'Kopi stays archived after restoring Makan (no automatic restore)');

select lives_ok(
  $$update public.categories set archived = false where id = 'a1000000-0000-0000-0000-000000000003'$$,
  'restoring Jajan works while its parent is active');

update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000001';
select ok((select archived from public.categories where name = 'Jajan'),
  'archiving Makan again archives Jajan again');

select throws_ok(
  $$update public.categories set archived = false where id = 'a1000000-0000-0000-0000-000000000003'$$,
  'DS204', null, 'restoring Jajan under an archived parent is rejected');
select throws_ok(
  $$insert into public.categories (parent_id, name, type)
    values ('a1000000-0000-0000-0000-000000000001', 'Baru', 'expense')$$,
  'DS204', null, 'inserting an active sub-category under an archived parent is rejected');
select throws_ok(
  $$update public.categories set parent_id = 'a1000000-0000-0000-0000-000000000001'
     where id = 'a1000000-0000-0000-0000-000000000005'$$,
  'DS204', null, 'moving an active category under an archived parent is rejected');

-- ---------------------------------------------------------------------------
-- Transport is now the last active expense category
-- ---------------------------------------------------------------------------
select throws_ok(
  $$update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000005'$$,
  'DS201', null, 'archiving the last active expense category is rejected');
select throws_ok(
  $$update public.categories set type = 'income' where id = 'a1000000-0000-0000-0000-000000000005'$$,
  'DS201', null, 'changing the type of the last expense category is rejected');
select throws_ok(
  $$delete from public.categories where id = 'a1000000-0000-0000-0000-000000000005'$$,
  'DS201', null, 'deleting the last active expense category is rejected');

insert into public.categories (id, name, type, archived)
values ('a1000000-0000-0000-0000-000000000006', 'Lama', 'expense', true);
select lives_ok(
  $$delete from public.categories where id = 'a1000000-0000-0000-0000-000000000006'$$,
  'deleting an unused archived category works');
select throws_ok(
  $$delete from public.categories where id = 'a1000000-0000-0000-0000-000000000002'$$,
  '23503', null, 'deleting a category used on a line violates the foreign key');

-- ---------------------------------------------------------------------------
-- Type change of a used category, income archive
-- ---------------------------------------------------------------------------
select throws_ok(
  $$update public.categories set type = 'expense' where id = 'a1000000-0000-0000-0000-000000000004'$$,
  'DS203', null, 'changing the type of a used category is rejected');
select lives_ok(
  $$update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000004'$$,
  'archiving an income category is never limited');

-- ---------------------------------------------------------------------------
-- User B: RLS isolation and an independent guard
-- ---------------------------------------------------------------------------
select pg_temp.login_as('bbbbbbbb-0000-0000-0000-000000000002');

select lives_ok(
  $$update public.categories set archived = true where id = 'a1000000-0000-0000-0000-000000000005'$$,
  'B updating A''s last category matches no rows and does not error');

insert into public.categories (id, name, type)
values ('b1000000-0000-0000-0000-000000000001', 'Belanja', 'expense');
select throws_ok(
  $$update public.categories set archived = true where id = 'b1000000-0000-0000-0000-000000000001'$$,
  'DS201', null, 'B''s own first expense category is guarded independently');

select pg_temp.login_as('aaaaaaaa-0000-0000-0000-000000000001');
select ok(not (select archived from public.categories where name = 'Transport'),
  'A''s Transport is still active after B''s attempt');

-- ---------------------------------------------------------------------------
-- Template batch: the app inserts parents and their subs in one request
-- ---------------------------------------------------------------------------
select lives_ok(
  $$insert into public.categories (id, parent_id, name, type, sort_order)
    select id, parent_id, name, type, sort_order
    from jsonb_populate_recordset(null::public.categories, '[
      {"id": "a1000000-0000-0000-0000-000000000007", "parent_id": null,
       "name": "Tagihan", "type": "expense", "sort_order": 0},
      {"id": "a1000000-0000-0000-0000-000000000008", "parent_id": "a1000000-0000-0000-0000-000000000007",
       "name": "Listrik", "type": "expense", "sort_order": 0}
    ]'::jsonb)$$,
  'one insert can create a parent and its sub (template batch)');
select is((select count(*)::int from public.categories
            where parent_id = 'a1000000-0000-0000-0000-000000000007'), 1,
  'the sub from the batch is stored under its parent');

select pg_temp.logout();
select * from finish();
rollback;
