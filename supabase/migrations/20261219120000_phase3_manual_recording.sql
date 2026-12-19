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
