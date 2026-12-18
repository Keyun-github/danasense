-- DanaSense — Phase 1: core schema + Row Level Security.
--
-- Money is stored as bigint rupiah (no decimals).
-- Every table carries user_id (defaults to auth.uid()) and is protected by RLS:
-- a user can only see and change their own rows.
--
-- Integrity rules that belong to later phases (line totals = header total,
-- category type must match transaction type, last expense category cannot be
-- archived, create_transaction_with_lines RPC, report views) are added in
-- their own migrations in Phase 3 / Phase 6, together with their tests.

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.wallet_kind as enum ('bank', 'ewallet', 'cash', 'other');
create type public.category_type as enum ('expense', 'income');
create type public.transaction_type as enum ('expense', 'income', 'transfer');
create type public.transaction_source as enum ('manual', 'receipt', 'bca_transfer', 'qris');
create type public.line_kind as enum ('item', 'tax', 'service', 'discount', 'admin_fee', 'rounding', 'other');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.wallets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  name text not null check (length(btrim(name)) > 0),
  kind public.wallet_kind not null,
  opening_balance bigint not null default 0,
  archived boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  parent_id uuid references public.categories(id),
  name text not null check (length(btrim(name)) > 0),
  type public.category_type not null,
  icon text,
  color text,
  sort_order int not null default 0,
  archived boolean not null default false,
  created_at timestamptz not null default now(),
  check (parent_id is null or parent_id <> id)
);

create table public.extractions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  doc_type text not null check (doc_type in ('receipt', 'bca_transfer', 'qris_payment', 'unknown')),
  model text not null,
  raw_json jsonb not null,
  warnings jsonb not null default '[]',
  status text not null default 'draft' check (status in ('draft', 'saved', 'discarded')),
  created_at timestamptz not null default now()
);

create table public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  type public.transaction_type not null,
  wallet_id uuid not null references public.wallets(id),
  to_wallet_id uuid references public.wallets(id),
  occurred_at timestamptz not null,
  total_amount bigint not null check (total_amount >= 0),
  merchant_or_party text,
  note text,
  source public.transaction_source not null default 'manual',
  reference_no text,
  extraction_id uuid references public.extractions(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((type = 'transfer') = (to_wallet_id is not null)),
  check (to_wallet_id is null or to_wallet_id <> wallet_id)
);

create unique index transactions_ref_unique
  on public.transactions (user_id, source, reference_no)
  where reference_no is not null;

create table public.transaction_lines (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  transaction_id uuid not null references public.transactions(id) on delete cascade,
  category_id uuid not null references public.categories(id),
  description text,
  qty numeric(10,3),
  unit_price bigint,
  -- Sign rules for discount lines depend on open decision D1 (Phase 4).
  amount bigint not null,
  line_kind public.line_kind not null default 'item',
  sort_order int not null default 0
);

create table public.budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  category_id uuid not null references public.categories(id),
  month date not null check (extract(day from month) = 1),
  amount bigint not null check (amount > 0),
  unique (user_id, category_id, month)
);

-- Indexes for foreign keys / common filters
create index wallets_user_idx on public.wallets (user_id);
create index categories_user_idx on public.categories (user_id);
create index categories_parent_idx on public.categories (parent_id);
create index extractions_user_created_idx on public.extractions (user_id, created_at);
create index transactions_user_occurred_idx on public.transactions (user_id, occurred_at desc);
create index transactions_wallet_idx on public.transactions (wallet_id);
create index transactions_to_wallet_idx on public.transactions (to_wallet_id);
create index transactions_extraction_idx on public.transactions (extraction_id);
create index transaction_lines_tx_idx on public.transaction_lines (transaction_id);
create index transaction_lines_category_idx on public.transaction_lines (category_id);
create index transaction_lines_user_idx on public.transaction_lines (user_id);
create index budgets_category_idx on public.budgets (category_id);

-- ---------------------------------------------------------------------------
-- updated_at maintenance
-- ---------------------------------------------------------------------------
create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger transactions_set_updated_at
  before update on public.transactions
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Ownership checks
--
-- Foreign key checks bypass RLS, so without these triggers a user could point
-- a row at another user's wallet/category/transaction if they knew its id.
-- The functions are security definer so they can see the referenced row
-- regardless of RLS, and only ever compare user_id values.
-- ---------------------------------------------------------------------------
create function public.assert_same_owner(p_table text, p_id uuid, p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
begin
  if p_id is null then
    return;
  end if;

  execute format('select user_id from public.%I where id = $1', p_table)
    into v_owner
    using p_id;

  if v_owner is null or v_owner <> p_user_id then
    raise exception 'Referenced % row does not belong to the current user', p_table
      using errcode = '42501';
  end if;
end;
$$;

revoke all on function public.assert_same_owner(text, uuid, uuid) from public, anon, authenticated;

-- categories: parent must belong to the same user, have the same type,
-- and must itself be a top-level category (max. 2 levels).
create function public.categories_check_parent()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent record;
begin
  if new.parent_id is null then
    -- A category that becomes/stays top-level is fine, but a category that has
    -- children may not be moved under another parent (that would make 3 levels).
    return new;
  end if;

  select user_id, type, parent_id
    into v_parent
    from public.categories
   where id = new.parent_id;

  if not found or v_parent.user_id <> new.user_id then
    raise exception 'Parent category does not belong to the current user'
      using errcode = '42501';
  end if;

  if v_parent.type <> new.type then
    raise exception 'Sub-category must have the same type as its parent'
      using errcode = '23514';
  end if;

  if v_parent.parent_id is not null then
    raise exception 'Categories support at most 2 levels'
      using errcode = '23514';
  end if;

  if exists (select 1 from public.categories c where c.parent_id = new.id) then
    raise exception 'A category that has sub-categories cannot become a sub-category'
      using errcode = '23514';
  end if;

  return new;
end;
$$;

create trigger categories_check_parent
  before insert or update of parent_id, type, user_id on public.categories
  for each row execute function public.categories_check_parent();

-- A parent's type cannot change while it has children of the old type.
create function public.categories_check_children_type()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.type <> old.type
     and exists (select 1 from public.categories c where c.parent_id = new.id) then
    raise exception 'Cannot change the type of a category that has sub-categories'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create trigger categories_check_children_type
  before update of type on public.categories
  for each row execute function public.categories_check_children_type();

create function public.transactions_check_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.assert_same_owner('wallets', new.wallet_id, new.user_id);
  perform public.assert_same_owner('wallets', new.to_wallet_id, new.user_id);
  perform public.assert_same_owner('extractions', new.extraction_id, new.user_id);
  return new;
end;
$$;

create trigger transactions_check_owner
  before insert or update on public.transactions
  for each row execute function public.transactions_check_owner();

create function public.transaction_lines_check_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.assert_same_owner('transactions', new.transaction_id, new.user_id);
  perform public.assert_same_owner('categories', new.category_id, new.user_id);
  return new;
end;
$$;

create trigger transaction_lines_check_owner
  before insert or update on public.transaction_lines
  for each row execute function public.transaction_lines_check_owner();

create function public.budgets_check_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.assert_same_owner('categories', new.category_id, new.user_id);
  return new;
end;
$$;

create trigger budgets_check_owner
  before insert or update on public.budgets
  for each row execute function public.budgets_check_owner();

revoke all on function public.categories_check_parent() from public, anon, authenticated;
revoke all on function public.categories_check_children_type() from public, anon, authenticated;
revoke all on function public.transactions_check_owner() from public, anon, authenticated;
revoke all on function public.transaction_lines_check_owner() from public, anon, authenticated;
revoke all on function public.budgets_check_owner() from public, anon, authenticated;
revoke all on function public.set_updated_at() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Gate helper (used by the app and by the extract-document Edge Function)
-- ---------------------------------------------------------------------------
create function public.has_active_expense_category()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1
      from public.categories
     where user_id = auth.uid()
       and type = 'expense'
       and not archived
  );
$$;

revoke all on function public.has_active_expense_category() from public, anon;
grant execute on function public.has_active_expense_category() to authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.wallets enable row level security;
alter table public.categories enable row level security;
alter table public.extractions enable row level security;
alter table public.transactions enable row level security;
alter table public.transaction_lines enable row level security;
alter table public.budgets enable row level security;

do $$
declare
  t text;
begin
  foreach t in array array[
    'wallets', 'categories', 'extractions',
    'transactions', 'transaction_lines', 'budgets'
  ]
  loop
    execute format(
      'create policy "%1$s_select_own" on public.%1$I for select to authenticated
         using (user_id = (select auth.uid()))', t);
    execute format(
      'create policy "%1$s_insert_own" on public.%1$I for insert to authenticated
         with check (user_id = (select auth.uid()))', t);
    execute format(
      'create policy "%1$s_update_own" on public.%1$I for update to authenticated
         using (user_id = (select auth.uid()))
         with check (user_id = (select auth.uid()))', t);
    execute format(
      'create policy "%1$s_delete_own" on public.%1$I for delete to authenticated
         using (user_id = (select auth.uid()))', t);

    -- Only signed-in users use the Data API; anon gets nothing.
    execute format('revoke all on public.%I from anon', t);
    execute format(
      'grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end;
$$;
