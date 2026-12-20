-- DanaSense — Phase 3 Part 3: creating a transaction is safe to repeat.
--
-- The app sends its own id (p_id) with a new transaction. When the reply to a
-- save is lost, the app cannot know whether it was stored, so the user saves
-- again with the same id. Instead of recording a second transaction, the one
-- already stored is brought to the values of the latest call.
--
-- Only p_id is new; everything else matches 20261219122653. The old function is
-- dropped because two overloads would make the API call ambiguous.

drop function public.create_transaction_with_lines(
  public.transaction_type, uuid, timestamptz, jsonb, uuid, bigint, text, text);

-- p_id: null generates an id. An id that already belongs to the caller updates
-- that transaction (DS304 when the type differs). Another user's id is invisible
-- here and fails on the primary key (23505).
create function public.create_transaction_with_lines(
  p_type public.transaction_type,
  p_wallet_id uuid,
  p_occurred_at timestamptz,
  p_lines jsonb default '[]'::jsonb,
  p_to_wallet_id uuid default null,
  p_amount bigint default null,
  p_merchant_or_party text default null,
  p_note text default null,
  p_id uuid default null
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_existing_type public.transaction_type;
  v_cats uuid[];
  v_count bigint;
  v_sum bigint;
  v_total bigint;
  v_id uuid;
begin
  if p_id is not null then
    select t.type into v_existing_type
      from public.transactions t
     where t.id = p_id and t.user_id = auth.uid();
    if found then
      if v_existing_type <> p_type then
        raise exception using errcode = 'DS304',
          message = 'A transaction type cannot be changed';
      end if;
      perform public.update_transaction_with_lines(
        p_id, p_wallet_id, p_occurred_at, p_lines, p_to_wallet_id, p_amount,
        p_merchant_or_party, p_note);
      return p_id;
    end if;
  end if;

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
    (id, type, wallet_id, to_wallet_id, occurred_at, total_amount, merchant_or_party, note)
  values
    (coalesce(p_id, gen_random_uuid()), p_type, p_wallet_id, p_to_wallet_id, p_occurred_at, v_total,
     nullif(btrim(p_merchant_or_party), ''), nullif(btrim(p_note), ''))
  returning id into v_id;

  insert into public.transaction_lines
    (transaction_id, category_id, amount, description, line_kind, sort_order)
  select v_id, l.category_id, l.amount, l.description, 'item', l.sort_order
    from private.parse_manual_lines(p_lines) l;

  return v_id;
end;
$$;

revoke all on function public.create_transaction_with_lines(
  public.transaction_type, uuid, timestamptz, jsonb, uuid, bigint, text, text, uuid) from public, anon;
grant execute on function public.create_transaction_with_lines(
  public.transaction_type, uuid, timestamptz, jsonb, uuid, bigint, text, text, uuid) to authenticated;
