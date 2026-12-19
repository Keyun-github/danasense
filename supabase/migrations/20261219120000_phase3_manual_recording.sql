-- DanaSense — Phase 3: manual recording rules (wallets, categories, transactions).
--
-- Custom errors are raised with a SQLSTATE the app maps to Indonesian messages.
-- Messages are in English.
--
-- | Code    | Raised when                                                                              |
-- | ------- | ---------------------------------------------------------------------------------------- |
-- | `DS101` | An archived wallet is the source/destination of a new transaction, or is newly chosen on edit |
-- | `DS102` | A signed-in user archives or deletes the primary wallet, or an archived wallet is made primary |
-- | `DS103` | A signed-in user's wallets would be left without a primary wallet (checked at commit); change the primary only with set_primary_wallet |
-- | `DS201` | The last active expense category would stop being one (archive, delete, or type change)  |
-- | `DS202` | An archived category is chosen for a line it was not already on                          |
-- | `DS203` | A line's category type differs from its transaction type, or a used category changes type |
-- | `DS204` | An active sub-category would sit under an archived parent                                |
-- | `DS301` | An expense/income has no lines, or sum of line `amount` <> `total_amount` (deferred)     |
-- | `DS302` | A transfer has lines                                                                     |
-- | `DS303` | A manual line amount or a transfer amount is <= 0                                        |
-- | `DS304` | An update changes a transaction's `type`                                                 |
-- | `22023` | Malformed RPC arguments (missing field, transfer without destination, lines not an array) |
-- | `P0002` | RPC target transaction/wallet does not exist for the caller                              |

-- ---------------------------------------------------------------------------
-- Wallets
-- ---------------------------------------------------------------------------
alter table public.wallets
  add column is_primary boolean not null default false,
  add column opening_balance_at timestamptz;

-- Existing rows: the opening balance is dated at creation, and each user's
-- oldest non-archived wallet becomes primary.
update public.wallets set opening_balance_at = created_at;

alter table public.wallets
  alter column opening_balance_at set default now(),
  alter column opening_balance_at set not null;

update public.wallets w
   set is_primary = true
  from (
    select distinct on (user_id) id
      from public.wallets
     where not archived
     order by user_id, created_at, id
  ) first_wallet
 where w.id = first_wallet.id;

create unique index wallets_one_primary_per_user
  on public.wallets (user_id) where is_primary;

-- A non-archived wallet becomes primary when the user has no primary yet.
-- Trigger names sort alphabetically: this runs before wallets_guard.
create function public.wallets_default_primary()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not new.archived
     and not new.is_primary
     and not exists (
       select 1 from public.wallets
        where user_id = new.user_id and is_primary
     ) then
    new.is_primary := true;
  end if;
  return new;
end;
$$;

create trigger wallets_default_primary
  before insert on public.wallets
  for each row execute function public.wallets_default_primary();

-- An archived wallet cannot be primary, and a signed-in user cannot archive
-- the primary wallet (move the primary first with set_primary_wallet).
create function public.wallets_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.is_primary and new.archived then
    raise exception using errcode = 'DS102',
      message = 'An archived wallet cannot be the primary wallet';
  end if;
  if tg_op = 'UPDATE' and old.is_primary and new.archived and not old.archived
     and auth.uid() is not null then
    raise exception using errcode = 'DS102',
      message = 'The primary wallet cannot be archived';
  end if;
  return new;
end;
$$;

create trigger wallets_guard
  before insert or update on public.wallets
  for each row execute function public.wallets_guard();

-- Deleting the primary wallet is blocked for signed-in users. An admin or an
-- auth-user cascade has no JWT (auth.uid() is null) and must pass.
create function public.wallets_guard_delete()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.is_primary and auth.uid() is not null then
    raise exception using errcode = 'DS102',
      message = 'The primary wallet cannot be deleted';
  end if;
  return old;
end;
$$;

create trigger wallets_guard_delete
  before delete on public.wallets
  for each row execute function public.wallets_guard_delete();

-- A signed-in user who has wallets must always have a primary one. Checked at
-- commit so set_primary_wallet (clear, then set) passes. Admin / auth-user
-- cascade (auth.uid() is null) is skipped.
create function public.wallets_require_primary()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is not null
     and exists (select 1 from public.wallets where user_id = new.user_id)
     and not exists (
       select 1 from public.wallets
        where user_id = new.user_id and is_primary
     ) then
    raise exception using errcode = 'DS103',
      message = 'A user''s wallets must include a primary wallet; change it with set_primary_wallet';
  end if;
  return null;
end;
$$;

create constraint trigger wallets_require_primary
  after insert or update of is_primary, archived on public.wallets
  deferrable initially deferred
  for each row execute function public.wallets_require_primary();

revoke all on function public.wallets_default_primary() from public, anon, authenticated;
revoke all on function public.wallets_require_primary() from public, anon, authenticated;
revoke all on function public.wallets_guard() from public, anon, authenticated;
revoke all on function public.wallets_guard_delete() from public, anon, authenticated;

-- Moves the primary flag to one of the caller's wallets. Two statements, because
-- the partial unique index is not deferrable. A failure (for example an archived
-- target) rolls back both.
create function public.set_primary_wallet(p_wallet_id uuid)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.wallets
     where id = p_wallet_id and user_id = auth.uid()
  ) then
    raise exception using errcode = 'P0002', message = 'Wallet not found';
  end if;

  update public.wallets set is_primary = false
   where user_id = auth.uid() and is_primary;
  update public.wallets set is_primary = true
   where id = p_wallet_id and user_id = auth.uid();
end;
$$;

revoke all on function public.set_primary_wallet(uuid) from public, anon;
grant execute on function public.set_primary_wallet(uuid) to authenticated;

-- Gate helper: scanning is locked until the user has at least one active wallet.
create function public.has_active_wallet()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1
      from public.wallets
     where user_id = auth.uid()
       and not archived
  );
$$;

revoke all on function public.has_active_wallet() from public, anon;
grant execute on function public.has_active_wallet() to authenticated;

-- ---------------------------------------------------------------------------
-- Categories
-- ---------------------------------------------------------------------------
-- Guards on insert/update. Trigger names sort after Phase 1's categories_check_*,
-- so their 23514/42501 checks still win.
--   DS201: the last active expense category stops being one (archive, type change)
--   DS203: a category used on a transaction line changes type
--   DS204: an active sub-category would sit under an archived parent
-- Runs as the caller: RLS limits the lookups to the caller's own rows, and the
-- user_id filters keep the checks per user for admin sessions.
create function public.categories_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if old.type = 'expense' and not old.archived
       and (new.archived or new.type <> 'expense')
       and not exists (
         select 1 from public.categories c
          where c.user_id = new.user_id
            and c.type = 'expense'
            and not c.archived
            and c.id <> new.id
       ) then
      raise exception using errcode = 'DS201',
        message = 'The last active expense category cannot be archived or change type';
    end if;

    if new.type <> old.type
       and exists (
         select 1 from public.transaction_lines l where l.category_id = new.id
       ) then
      raise exception using errcode = 'DS203',
        message = 'A category used on a transaction cannot change type';
    end if;
  end if;

  if not new.archived and new.parent_id is not null
     and exists (
       select 1 from public.categories p
        where p.id = new.parent_id and p.archived
     ) then
    raise exception using errcode = 'DS204',
      message = 'An active sub-category cannot be under an archived parent';
  end if;

  return new;
end;
$$;

create trigger categories_guard
  before insert or update of archived, type, parent_id on public.categories
  for each row execute function public.categories_guard();

-- The last active expense category cannot be deleted by a signed-in user. An
-- admin or an auth-user cascade has no JWT (auth.uid() is null) and must pass.
create function public.categories_guard_delete()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is not null
     and old.type = 'expense' and not old.archived
     and not exists (
       select 1 from public.categories c
        where c.user_id = old.user_id
          and c.type = 'expense'
          and not c.archived
          and c.id <> old.id
     ) then
    raise exception using errcode = 'DS201',
      message = 'The last active expense category cannot be deleted';
  end if;
  return old;
end;
$$;

create trigger categories_guard_delete
  before delete on public.categories
  for each row execute function public.categories_guard_delete();

-- Archiving a top-level category archives its sub-categories in one update. Each
-- sub-category goes through categories_guard, so when that would archive the
-- last active expense category the whole statement (parent included) fails.
create function public.categories_archive_children()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.parent_id is null and new.archived and not old.archived then
    update public.categories
       set archived = true
     where parent_id = new.id and not archived;
  end if;
  return null;
end;
$$;

create trigger categories_archive_children
  after update of archived on public.categories
  for each row execute function public.categories_archive_children();

revoke all on function public.categories_guard() from public, anon, authenticated;
revoke all on function public.categories_guard_delete() from public, anon, authenticated;
revoke all on function public.categories_archive_children() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Transaction integrity
-- ---------------------------------------------------------------------------
-- Row rules on transactions (immediate):
--   DS303: a transfer amount is <= 0
--   DS304: an update changes the transaction type
-- Trigger names sort after Phase 1's *_check_owner, so owner errors (42501) win.
create function public.transactions_check_rules()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.type = 'transfer' and new.total_amount <= 0 then
    raise exception using errcode = 'DS303',
      message = 'A transfer amount must be greater than zero';
  end if;
  if tg_op = 'UPDATE' and new.type <> old.type then
    raise exception using errcode = 'DS304',
      message = 'A transaction type cannot be changed';
  end if;
  return new;
end;
$$;

create trigger transactions_check_rules
  before insert or update on public.transactions
  for each row execute function public.transactions_check_rules();

-- Row rules on transaction_lines (immediate):
--   DS302: the parent is a transfer (transfers have no lines)
--   DS203: the category type differs from the transaction type
-- Runs as the caller: when the parent or category is invisible (RLS), nothing is
-- raised here because transaction_lines_check_owner has already raised 42501.
create function public.transaction_lines_check_rules()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_tx_type public.transaction_type;
  v_cat_type public.transaction_type;
begin
  select t.type into v_tx_type
    from public.transactions t where t.id = new.transaction_id;
  if not found then
    return new;
  end if;

  if v_tx_type = 'transfer' then
    raise exception using errcode = 'DS302',
      message = 'A transfer cannot have lines';
  end if;

  select c.type::text::public.transaction_type into v_cat_type
    from public.categories c where c.id = new.category_id;
  if found and v_cat_type <> v_tx_type then
    raise exception using errcode = 'DS203',
      message = 'The category type must match the transaction type';
  end if;
  return new;
end;
$$;

create trigger transaction_lines_check_rules
  before insert or update on public.transaction_lines
  for each row execute function public.transaction_lines_check_rules();

-- Deferred total check (DS301 / DS302). Does nothing when the transaction no
-- longer exists (e.g. deleted together with its lines).
create function public.check_transaction_total(p_transaction_id uuid)
returns void
language plpgsql
set search_path = ''
as $$
declare
  v_type public.transaction_type;
  v_total bigint;
  v_count bigint;
  v_sum bigint;
begin
  select t.type, t.total_amount into v_type, v_total
    from public.transactions t where t.id = p_transaction_id;
  if not found then
    return;
  end if;

  select count(*), coalesce(sum(l.amount), 0)::bigint into v_count, v_sum
    from public.transaction_lines l where l.transaction_id = p_transaction_id;

  if v_type = 'transfer' then
    if v_count > 0 then
      raise exception using errcode = 'DS302',
        message = 'A transfer cannot have lines';
    end if;
  elsif v_count = 0 or v_sum <> v_total then
    raise exception using errcode = 'DS301',
      message = 'The line amounts must add up to the transaction total';
  end if;
end;
$$;

-- The wrappers run as definer so they may call the ungranted helper.
create function public.transactions_check_lines_total()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.check_transaction_total(new.id);
  return null;
end;
$$;

create constraint trigger transactions_check_lines_total
  after insert or update on public.transactions
  deferrable initially deferred
  for each row execute function public.transactions_check_lines_total();

create function public.transaction_lines_check_total()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op in ('UPDATE', 'DELETE') then
    perform public.check_transaction_total(old.transaction_id);
  end if;
  if tg_op in ('INSERT', 'UPDATE') then
    perform public.check_transaction_total(new.transaction_id);
  end if;
  return null;
end;
$$;

create constraint trigger transaction_lines_check_total
  after insert or update or delete on public.transaction_lines
  deferrable initially deferred
  for each row execute function public.transaction_lines_check_total();

revoke all on function public.transactions_check_rules() from public, anon, authenticated;
revoke all on function public.transaction_lines_check_rules() from public, anon, authenticated;
revoke all on function public.check_transaction_total(uuid) from public, anon, authenticated;
revoke all on function public.transactions_check_lines_total() from public, anon, authenticated;
revoke all on function public.transaction_lines_check_total() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Transaction RPCs
-- ---------------------------------------------------------------------------
-- The app creates and edits transactions only through these two functions, so a
-- header and its lines always change together. Both run as the caller (security
-- invoker): RLS and the Phase 1 owner triggers still apply, and a wallet or
-- category that belongs to someone else surfaces as 42501 on insert.
--
-- The rules shared by both functions live in two pure helpers in the `private`
-- schema, which PostgREST does not expose (supabase/config.jsonc lists only
-- public and graphql_public). The helpers read no tables. Because the RPCs run
-- as the caller, `authenticated` needs usage on the schema and execute on them.
--
-- p_lines is a JSON array: [{"category_id": uuid, "amount": int, "description": text|null}].
-- It is validated before anything is written:
--   22023  not an array, an element that is not an object, a missing/non-uuid
--          category_id, or an amount that is not an integer number
--   DS303  amount <= 0
-- expense/income: lines required (DS301), p_to_wallet_id and p_amount must be
--   null (22023), total_amount is the sum of the lines.
-- transfer: no lines (DS302), p_to_wallet_id required (22023), p_amount > 0 (DS303).
-- Blank texts become null; surrounding spaces are trimmed.

create schema private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

-- Parses and validates p_lines; returns the lines in array order.
create function private.parse_manual_lines(p_lines jsonb)
returns table (category_id uuid, amount bigint, description text, sort_order int)
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_el jsonb;
  v_idx int := 0;
  v_cat uuid;
  v_amt numeric;
begin
  if p_lines is null or jsonb_typeof(p_lines) <> 'array' then
    raise exception using errcode = '22023', message = 'p_lines must be a JSON array';
  end if;
  for v_el in select e from jsonb_array_elements(p_lines) as e loop
    v_idx := v_idx + 1;
    if jsonb_typeof(v_el) <> 'object' then
      raise exception using errcode = '22023', message = format('Line %s must be an object', v_idx);
    end if;
    if jsonb_typeof(v_el -> 'category_id') is distinct from 'string' then
      raise exception using errcode = '22023', message = format('Line %s needs a category_id', v_idx);
    end if;
    begin
      v_cat := (v_el ->> 'category_id')::uuid;
    exception when invalid_text_representation then
      raise exception using errcode = '22023', message = format('Line %s has an invalid category_id', v_idx);
    end;
    if jsonb_typeof(v_el -> 'amount') is distinct from 'number' then
      raise exception using errcode = '22023', message = format('Line %s needs an integer amount', v_idx);
    end if;
    v_amt := (v_el ->> 'amount')::numeric;
    if v_amt <> trunc(v_amt) then
      raise exception using errcode = '22023', message = format('Line %s amount must be an integer', v_idx);
    end if;
    if v_amt <= 0 then
      raise exception using errcode = 'DS303', message = format('Line %s amount must be greater than zero', v_idx);
    end if;
    if v_el ? 'description' and jsonb_typeof(v_el -> 'description') not in ('string', 'null') then
      raise exception using errcode = '22023', message = format('Line %s description must be text', v_idx);
    end if;
    category_id := v_cat;
    amount := v_amt::bigint;
    description := nullif(btrim(v_el ->> 'description'), '');
    sort_order := v_idx - 1;
    return next;
  end loop;
end;
$$;

-- Shape rules per transaction type, given the parsed line count.
create function private.check_manual_shape(
  p_type public.transaction_type,
  p_line_count bigint,
  p_to_wallet_id uuid,
  p_amount bigint
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if p_type = 'transfer' then
    if p_line_count > 0 then
      raise exception using errcode = 'DS302', message = 'A transfer cannot have lines';
    end if;
    if p_to_wallet_id is null or p_amount is null then
      raise exception using errcode = '22023', message = 'A transfer needs a destination wallet and an amount';
    end if;
    if p_amount <= 0 then
      raise exception using errcode = 'DS303', message = 'A transfer amount must be greater than zero';
    end if;
  else
    if p_to_wallet_id is not null or p_amount is not null then
      raise exception using errcode = '22023', message = 'Only a transfer takes a destination wallet or an amount';
    end if;
    if p_line_count = 0 then
      raise exception using errcode = 'DS301', message = 'An expense or income needs at least one line';
    end if;
  end if;
end;
$$;

revoke all on function private.parse_manual_lines(jsonb) from public, anon;
revoke all on function private.check_manual_shape(public.transaction_type, bigint, uuid, bigint) from public, anon;
grant execute on function private.parse_manual_lines(jsonb) to authenticated;
grant execute on function private.check_manual_shape(public.transaction_type, bigint, uuid, bigint) to authenticated;

create function public.create_transaction_with_lines(
  p_type public.transaction_type,
  p_wallet_id uuid,
  p_occurred_at timestamptz,
  p_lines jsonb default '[]'::jsonb,
  p_to_wallet_id uuid default null,
  p_amount bigint default null,
  p_merchant_or_party text default null,
  p_note text default null
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_cats uuid[];
  v_count bigint;
  v_sum bigint;
  v_total bigint;
  v_id uuid;
begin
  select coalesce(array_agg(l.category_id), '{}'), count(*), coalesce(sum(l.amount), 0)::bigint
    into v_cats, v_count, v_sum
    from private.parse_manual_lines(p_lines) l;
  perform private.check_manual_shape(p_type, v_count, p_to_wallet_id, p_amount);
  v_total := case when p_type = 'transfer' then p_amount else v_sum end;

  -- Archived wallets and categories cannot be chosen for a new transaction.
  if exists (
    select 1 from public.wallets w
     where w.id in (p_wallet_id, p_to_wallet_id) and w.archived
  ) then
    raise exception using errcode = 'DS101', message = 'An archived wallet cannot be used';
  end if;
  if exists (
    select 1 from public.categories c
     where c.id = any (v_cats) and c.archived
  ) then
    raise exception using errcode = 'DS202', message = 'An archived category cannot be used';
  end if;

  insert into public.transactions
    (type, wallet_id, to_wallet_id, occurred_at, total_amount, merchant_or_party, note)
  values
    (p_type, p_wallet_id, p_to_wallet_id, p_occurred_at, v_total,
     nullif(btrim(p_merchant_or_party), ''), nullif(btrim(p_note), ''))
  returning id into v_id;

  insert into public.transaction_lines
    (transaction_id, category_id, amount, description, line_kind, sort_order)
  select v_id, l.category_id, l.amount, l.description, 'item', l.sort_order
    from private.parse_manual_lines(p_lines) l;

  return v_id;
end;
$$;

create function public.update_transaction_with_lines(
  p_id uuid,
  p_wallet_id uuid,
  p_occurred_at timestamptz,
  p_lines jsonb default '[]'::jsonb,
  p_to_wallet_id uuid default null,
  p_amount bigint default null,
  p_merchant_or_party text default null,
  p_note text default null
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_row public.transactions;
  v_cats uuid[];
  v_count bigint;
  v_sum bigint;
  v_total bigint;
begin
  -- Validate the input before touching anything.
  select coalesce(array_agg(l.category_id), '{}'), count(*), coalesce(sum(l.amount), 0)::bigint
    into v_cats, v_count, v_sum
    from private.parse_manual_lines(p_lines) l;

  -- Lock the caller's row. type, source, extraction_id and reference_no stay as they are.
  select * into v_row
    from public.transactions t
   where t.id = p_id and t.user_id = auth.uid()
     for update;
  if not found then
    raise exception using errcode = 'P0002', message = 'Transaction not found';
  end if;

  perform private.check_manual_shape(v_row.type, v_count, p_to_wallet_id, p_amount);
  v_total := case when v_row.type = 'transfer' then p_amount else v_sum end;

  -- An archived wallet may stay; choosing one newly is not allowed.
  if exists (
    select 1 from public.wallets w
     where w.archived
       and ((w.id = p_wallet_id and w.id is distinct from v_row.wallet_id)
         or (w.id = p_to_wallet_id and w.id is distinct from v_row.to_wallet_id))
  ) then
    raise exception using errcode = 'DS101', message = 'An archived wallet cannot be newly chosen';
  end if;
  -- An archived category may stay only if it is already on this transaction.
  if exists (
    select 1 from public.categories c
     where c.id = any (v_cats) and c.archived
       and not exists (
         select 1 from public.transaction_lines l
          where l.transaction_id = p_id and l.category_id = c.id)
  ) then
    raise exception using errcode = 'DS202', message = 'An archived category cannot be newly chosen';
  end if;

  update public.transactions
     set wallet_id = p_wallet_id,
         to_wallet_id = p_to_wallet_id,
         occurred_at = p_occurred_at,
         total_amount = v_total,
         merchant_or_party = nullif(btrim(p_merchant_or_party), ''),
         note = nullif(btrim(p_note), ''),
         updated_at = now()
   where id = p_id;

  delete from public.transaction_lines where transaction_id = p_id;
  insert into public.transaction_lines
    (transaction_id, category_id, amount, description, line_kind, sort_order)
  select p_id, l.category_id, l.amount, l.description, 'item', l.sort_order
    from private.parse_manual_lines(p_lines) l;
end;
$$;

revoke all on function public.create_transaction_with_lines(
  public.transaction_type, uuid, timestamptz, jsonb, uuid, bigint, text, text) from public, anon;
revoke all on function public.update_transaction_with_lines(
  uuid, uuid, timestamptz, jsonb, uuid, bigint, text, text) from public, anon;
grant execute on function public.create_transaction_with_lines(
  public.transaction_type, uuid, timestamptz, jsonb, uuid, bigint, text, text) to authenticated;
grant execute on function public.update_transaction_with_lines(
  uuid, uuid, timestamptz, jsonb, uuid, bigint, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Read model
-- ---------------------------------------------------------------------------
-- Wallet balances: opening_balance plus the effect of every transaction dated at
-- or after that wallet's own opening_balance_at. A transfer is evaluated per
-- side: it leaves the source wallet and enters the destination wallet, each
-- checked against its own opening date. Archived wallets stay in the view.
-- security_invoker makes RLS apply as the caller. sum() returns numeric, so the
-- result is cast back to bigint.
create view public.v_wallet_balances with (security_invoker = true) as
select
  w.id as wallet_id,
  w.name,
  w.kind,
  w.is_primary,
  w.archived,
  w.opening_balance,
  w.opening_balance_at,
  (w.opening_balance + coalesce((
    select sum(
      case
        when t.type = 'income' and t.wallet_id = w.id then t.total_amount
        when t.type = 'expense' and t.wallet_id = w.id then -t.total_amount
        when t.type = 'transfer' and t.wallet_id = w.id then -t.total_amount
        when t.type = 'transfer' and t.to_wallet_id = w.id then t.total_amount
        else 0
      end)
      from public.transactions t
     where (t.wallet_id = w.id or t.to_wallet_id = w.id)
       and t.occurred_at >= w.opening_balance_at
  ), 0))::bigint as balance
from public.wallets w;

revoke all on public.v_wallet_balances from public, anon, authenticated;
grant select on public.v_wallet_balances to authenticated;

-- Total of expense transactions in the half-open range [p_from, p_to); 0 if none.
-- Runs as the caller, so RLS limits it to the caller's own transactions.
create function public.expense_total_between(p_from timestamptz, p_to timestamptz)
returns bigint
language sql stable security invoker set search_path = ''
as $$
  select coalesce(sum(t.total_amount), 0)::bigint
    from public.transactions t
   where t.type = 'expense'
     and t.occurred_at >= p_from
     and t.occurred_at < p_to;
$$;

revoke all on function public.expense_total_between(timestamptz, timestamptz) from public, anon;
grant execute on function public.expense_total_between(timestamptz, timestamptz) to authenticated;
