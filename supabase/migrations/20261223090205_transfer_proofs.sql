-- DanaSense — Phase 5 Part 1: saving BCA transfer proofs and QRIS proofs.
--
-- A proof is one transaction: an expense, or a transfer between the user's own
-- wallets. An admin fee is a second expense that points to it, so the wallet
-- balance and the expense reports are right without splitting the transfer.
--
-- Errors of save_proof_transaction: those of create_transaction_with_lines, and
--   22023: p_id, p_final or p_fee_amount is missing or malformed, the scan is not
--          a BCA or QRIS proof, the type is income (decision D8), or a QRIS
--          payment is saved as a transfer or with a fee
--   P0002: the scan does not exist for the caller
--   23505: another transaction has the reference number, the scan was already
--          recorded under another id, or p_id belongs to a transaction that did
--          not come from this scan

-- ---------------------------------------------------------------------------
-- Admin fees
-- ---------------------------------------------------------------------------
-- Only set on an admin fee: the transfer it was paid for.
alter table public.transactions
  add column related_transaction_id uuid references public.transactions(id) on delete cascade,
  add check (related_transaction_id <> id);

create index transactions_related_idx on public.transactions (related_transaction_id);

create or replace function public.transactions_check_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.assert_same_owner('wallets', new.wallet_id, new.user_id);
  perform public.assert_same_owner('wallets', new.to_wallet_id, new.user_id);
  perform public.assert_same_owner('extractions', new.extraction_id, new.user_id);
  perform public.assert_same_owner('transactions', new.related_transaction_id, new.user_id);
  return new;
end;
$$;

-- One proof is one transaction, next to its fee.
create unique index transactions_proof_extraction_key
  on public.transactions (extraction_id)
  where source in ('bca_transfer', 'qris') and related_transaction_id is null;

-- ---------------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------------
create table public.user_settings (
  user_id uuid primary key default auth.uid() references auth.users on delete cascade,
  -- Decision D2: chosen once, then filled in for every admin fee.
  admin_fee_category_id uuid references public.categories(id) on delete set null,
  updated_at timestamptz not null default now()
);

create index user_settings_admin_fee_category_idx on public.user_settings (admin_fee_category_id);

create trigger user_settings_set_updated_at
  before update on public.user_settings
  for each row execute function public.set_updated_at();

create function public.user_settings_check_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.assert_same_owner('categories', new.admin_fee_category_id, new.user_id);
  return new;
end;
$$;

create trigger user_settings_check_owner
  before insert or update on public.user_settings
  for each row execute function public.user_settings_check_owner();

revoke all on function public.user_settings_check_owner() from public, anon, authenticated;

alter table public.user_settings enable row level security;

create policy "user_settings_select_own" on public.user_settings
  for select to authenticated using (user_id = (select auth.uid()));
create policy "user_settings_insert_own" on public.user_settings
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "user_settings_update_own" on public.user_settings
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

revoke all on public.user_settings from anon, authenticated;
grant select, insert, update on public.user_settings to authenticated;

-- ---------------------------------------------------------------------------
-- Saving a proof
-- ---------------------------------------------------------------------------
-- Records the transaction, its fee and the fixed fee category, and marks the scan
-- as saved: all or nothing. Safe to repeat with the same p_id, also with another
-- type or without the fee: what was recorded earlier is replaced as a whole.
create function public.save_proof_transaction(
  p_id uuid,
  p_extraction_id uuid,
  p_type public.transaction_type,      -- expense or transfer
  p_wallet_id uuid,
  p_to_wallet_id uuid,                 -- transfer only
  p_category_id uuid,                  -- expense only
  p_occurred_at timestamptz,
  p_amount bigint,                     -- without the fee
  p_merchant_or_party text,
  p_note text,
  p_reference_no text,
  p_fee_amount bigint,                 -- 0 for none
  p_fee_category_id uuid,
  p_final jsonb
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_doc_type text;
  v_source public.transaction_source;
  -- As the Edge Function compares it: referenceKey in normalize.ts.
  v_reference text := nullif(regexp_replace(p_reference_no, '\s', '', 'g'), '');
  v_fee_id uuid;
begin
  if p_id is null then
    raise exception using errcode = '22023', message = 'p_id is required';
  end if;
  if p_final is null or jsonb_typeof(p_final) <> 'object' then
    raise exception using errcode = '22023', message = 'p_final must be a JSON object';
  end if;
  if p_type is null or p_type not in ('expense', 'transfer') then
    raise exception using errcode = '22023', message = 'A proof is an expense or a transfer';
  end if;
  if p_fee_amount is null or p_fee_amount < 0 then
    raise exception using errcode = '22023', message = 'p_fee_amount must be 0 or more';
  end if;

  -- First on purpose: the row lock makes two saves of one proof wait for each
  -- other, so the second one replaces the transaction instead of failing (23505).
  update public.extractions
     set status = 'saved', final_json = p_final
   where id = p_extraction_id and user_id = auth.uid()
  returning doc_type into v_doc_type;
  if not found then
    raise exception using errcode = 'P0002', message = 'Scan not found';
  end if;

  v_source := case v_doc_type
    when 'bca_transfer' then 'bca_transfer'
    when 'qris_payment' then 'qris'
  end;
  if v_source is null then
    raise exception using errcode = '22023', message = 'The scan is not a BCA or QRIS proof';
  end if;
  if v_source = 'qris' and (p_type = 'transfer' or p_fee_amount > 0) then
    raise exception using errcode = '22023',
      message = 'A QRIS payment is an expense without an admin fee';
  end if;

  if exists (
    select 1 from public.transactions t
     where t.id = p_id and t.user_id = auth.uid()
       and t.extraction_id is distinct from p_extraction_id
  ) then
    raise exception using errcode = '23505',
      message = 'This id belongs to another transaction';
  end if;
  -- transactions_ref_unique only compares proofs of the same source.
  if exists (
    select 1 from public.transactions t
     where t.reference_no = v_reference and t.user_id = auth.uid() and t.id <> p_id
  ) then
    raise exception using errcode = '23505',
      message = 'The reference number belongs to another transaction';
  end if;

  -- Not an update: a transaction may not change its type (DS304). Its fee goes
  -- with it.
  delete from public.transactions where id = p_id and user_id = auth.uid();

  perform public.create_transaction_with_lines(
    p_type => p_type,
    p_wallet_id => p_wallet_id,
    p_occurred_at => p_occurred_at,
    p_lines => case when p_type = 'transfer' then '[]' else
      jsonb_build_array(jsonb_build_object('category_id', p_category_id, 'amount', p_amount)) end,
    p_to_wallet_id => p_to_wallet_id,
    p_amount => case when p_type = 'transfer' then p_amount end,
    p_merchant_or_party => p_merchant_or_party,
    p_note => p_note,
    p_id => p_id);
  update public.transactions
     set source = v_source, extraction_id = p_extraction_id, reference_no = v_reference
   where id = p_id and user_id = auth.uid();

  if p_fee_amount > 0 then
    v_fee_id := public.create_transaction_with_lines(
      p_type => 'expense',
      p_wallet_id => p_wallet_id,
      p_occurred_at => p_occurred_at,
      p_lines => jsonb_build_array(
        jsonb_build_object('category_id', p_fee_category_id, 'amount', p_fee_amount)),
      p_merchant_or_party => 'Biaya admin transfer');
    update public.transactions
       set source = v_source, extraction_id = p_extraction_id, related_transaction_id = p_id
     where id = v_fee_id and user_id = auth.uid();

    insert into public.user_settings (user_id, admin_fee_category_id)
    values (auth.uid(), p_fee_category_id)
    on conflict (user_id) do update
      set admin_fee_category_id = excluded.admin_fee_category_id;
  end if;

  return p_id;
end;
$$;

revoke all on function public.save_proof_transaction(
  uuid, uuid, public.transaction_type, uuid, uuid, uuid, timestamptz, bigint, text, text, text,
  bigint, uuid, jsonb) from public, anon;
grant execute on function public.save_proof_transaction(
  uuid, uuid, public.transaction_type, uuid, uuid, uuid, timestamptz, bigint, text, text, text,
  bigint, uuid, jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- Proofs read before this phase
-- ---------------------------------------------------------------------------
-- Decision D6: only the last 4 digits of the recipient's account are kept. New
-- proofs are masked by the Edge Function (mask.ts) before they are stored.
with proofs as (
  select id, raw_json #>> '{transfer,to_account}' as account
    from public.extractions
   where doc_type = 'bca_transfer'
), full_numbers as (
  select id, account, '••••' || right(regexp_replace(account, '\D', '', 'g'), 4) as masked
    from proofs
   where length(regexp_replace(account, '\D', '', 'g')) > 4
)
update public.extractions e
   set raw_json = e.raw_json || jsonb_build_object(
     'merchant_or_party', replace(e.raw_json ->> 'merchant_or_party', f.account, f.masked),
     'transfer', (e.raw_json -> 'transfer') || jsonb_build_object(
       'to_account', f.masked,
       'to_name', replace(e.raw_json #>> '{transfer,to_name}', f.account, f.masked),
       'note', replace(e.raw_json #>> '{transfer,note}', f.account, f.masked)))
  from full_numbers f
 where e.id = f.id;
