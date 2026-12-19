-- DanaSense — Phase 3: manual recording rules (wallets, categories, transactions).
--
-- Custom errors are raised with a SQLSTATE the app maps to Indonesian messages.
-- Messages are in English.
--
-- | Code    | Raised when                                                                              |
-- | ------- | ---------------------------------------------------------------------------------------- |
-- | `DS101` | An archived wallet is the source/destination of a new transaction, or is newly chosen on edit |
-- | `DS102` | A signed-in user archives or deletes the primary wallet, or an archived wallet is made primary |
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
security definer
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

revoke all on function public.wallets_default_primary() from public, anon, authenticated;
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
