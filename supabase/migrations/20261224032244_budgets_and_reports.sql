-- DanaSense — Phase 6: budgets and reports.
--
-- | Code    | Raised when                                                      |
-- | ------- | ---------------------------------------------------------------- |
-- | `DS501` | A budget is for something else than an expense parent category   |
-- | `DS502` | A new budget is for an archived category                         |

-- ---------------------------------------------------------------------------
-- Reports
-- ---------------------------------------------------------------------------
-- Expenses per category for each period between two neighbouring bounds, from the
-- first bound up to, but not including, the last. Period 1 starts at the first
-- bound; a period without expenses has no rows. The app sends the bounds, so a
-- month here is the same month as in the rest of the app. Sub-categories are not
-- added to their parent. Runs as the caller, so RLS limits it to their own rows.
create function public.expense_by_category(p_bounds timestamptz[])
returns table (period int, category_id uuid, amount bigint)
language sql stable security invoker set search_path = ''
as $$
  select width_bucket(t.occurred_at, p_bounds), l.category_id, sum(l.amount)::bigint
    from public.transactions t
    join public.transaction_lines l on l.transaction_id = t.id
   where t.type = 'expense'
     and t.occurred_at >= p_bounds[1]
     and t.occurred_at < p_bounds[cardinality(p_bounds)]
   group by 1, 2;
$$;

revoke all on function public.expense_by_category(timestamptz[]) from public, anon;
grant execute on function public.expense_by_category(timestamptz[]) to authenticated;

-- ---------------------------------------------------------------------------
-- Budgets
-- ---------------------------------------------------------------------------
-- Row rules on budgets: DS501 and DS502. Runs as the caller: when the category is
-- invisible (RLS), nothing is raised here because budgets_check_owner, which fires
-- first, has already raised 42501.
create function public.budgets_check_rules()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_type public.category_type;
  v_parent_id uuid;
  v_archived boolean;
begin
  select c.type, c.parent_id, c.archived into v_type, v_parent_id, v_archived
    from public.categories c where c.id = new.category_id;
  if not found then
    return new;
  end if;

  if v_type <> 'expense' or v_parent_id is not null then
    raise exception using errcode = 'DS501',
      message = 'A budget must be for an expense parent category';
  end if;

  -- Not simply "on insert": this also fires for an insert that ends as an update
  -- through ON CONFLICT, and an existing budget may still be changed.
  if v_archived and not exists (
    select 1 from public.budgets b
     where b.user_id = new.user_id
       and b.category_id = new.category_id
       and b.month = new.month
  ) then
    raise exception using errcode = 'DS502',
      message = 'An archived category cannot get a new budget';
  end if;
  return new;
end;
$$;

create trigger budgets_check_rules
  before insert or update on public.budgets
  for each row execute function public.budgets_check_rules();

revoke all on function public.budgets_check_rules() from public, anon, authenticated;
