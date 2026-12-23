-- DanaSense — Phase 4 Part 1: saving a scanned receipt.
--
-- extractions.raw_json holds the draft the app received (after normalizing), and
-- final_json what the user saved after correcting it. Comparing the two gives the
-- accuracy of the AI (tools/eval/score_scans.ts, which also documents the shape).
--
-- Errors: those of create_transaction_with_lines, and
--   22023: p_id or p_final is missing
--   P0002: the scan does not exist for the caller
--   DS301: the lines do not add up to p_final.total, what the user paid
--   23505: the scan was already recorded under another id, or p_id belongs to a
--          transaction that did not come from this scan

alter table public.extractions add column final_json jsonb;

-- One receipt is one transaction. Only for receipts: a transfer proof (Phase 5)
-- may also need a second transaction, for its fee.
create unique index transactions_receipt_extraction_key
  on public.transactions (extraction_id) where source = 'receipt';

-- Records the expense and marks its scan as saved, both or neither. Safe to
-- repeat with the same p_id: the transaction saved earlier gets the new values.
-- p_lines: as in create_transaction_with_lines, with tax and discounts already
-- divided over the amounts.
create function public.save_receipt_transaction(
  p_id uuid,
  p_extraction_id uuid,
  p_wallet_id uuid,
  p_occurred_at timestamptz,
  p_lines jsonb,
  p_merchant_or_party text,
  p_note text,
  p_final jsonb
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_total bigint;
begin
  if p_id is null then
    raise exception using errcode = '22023', message = 'p_id is required';
  end if;
  if p_final is null or jsonb_typeof(p_final) <> 'object' then
    raise exception using errcode = '22023', message = 'p_final must be a JSON object';
  end if;

  -- First on purpose: the row lock makes two saves with the same id wait for each
  -- other, so the second one updates the transaction instead of failing (23505).
  update public.extractions
     set status = 'saved', final_json = p_final
   where id = p_extraction_id and user_id = auth.uid();
  if not found then
    raise exception using errcode = 'P0002', message = 'Scan not found';
  end if;

  if exists (
    select 1 from public.transactions t
     where t.id = p_id and t.user_id = auth.uid()
       and t.extraction_id is distinct from p_extraction_id
  ) then
    raise exception using errcode = '23505',
      message = 'This id belongs to another transaction';
  end if;

  perform public.create_transaction_with_lines(
    p_type => 'expense',
    p_wallet_id => p_wallet_id,
    p_occurred_at => p_occurred_at,
    p_lines => p_lines,
    p_merchant_or_party => p_merchant_or_party,
    p_note => p_note,
    p_id => p_id);

  update public.transactions
     set source = 'receipt', extraction_id = p_extraction_id
   where id = p_id and user_id = auth.uid()
  returning total_amount into v_total;

  -- The app divides tax and discounts over the lines; a mistake there must not
  -- reach the balance.
  if (p_final -> 'total') is distinct from to_jsonb(v_total) then
    raise exception using errcode = 'DS301',
      message = 'The line amounts must add up to the amount paid';
  end if;

  return p_id;
end;
$$;

revoke all on function public.save_receipt_transaction(
  uuid, uuid, uuid, timestamptz, jsonb, text, text, jsonb) from public, anon;
grant execute on function public.save_receipt_transaction(
  uuid, uuid, uuid, timestamptz, jsonb, text, text, jsonb) to authenticated;
