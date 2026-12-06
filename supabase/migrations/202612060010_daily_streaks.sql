-- User-level daily app-open streaks. The local date is supplied by the client
-- so streak boundaries follow the user's timezone rather than database UTC.
create table if not exists public.daily_checkins (
  user_id uuid not null references auth.users(id) on delete cascade,
  checkin_date date not null,
  created_at timestamptz not null default now(),
  primary key (user_id, checkin_date)
);

alter table public.daily_checkins enable row level security;
drop policy if exists daily_checkins_own on public.daily_checkins;
create policy daily_checkins_own on public.daily_checkins
for select to authenticated using (user_id = auth.uid());

create or replace function public.record_daily_checkin(p_local_date date)
returns jsonb
language plpgsql security definer set search_path = public
as $$
declare
  v_current integer := 0;
  v_longest integer := 0;
  v_day date := p_local_date;
begin
  if auth.uid() is null then raise exception 'authentication_required'; end if;
  if p_local_date < current_date - 1 or p_local_date > current_date + 1 then
    raise exception 'invalid_local_date';
  end if;

  insert into public.daily_checkins(user_id, checkin_date)
  values (auth.uid(), p_local_date)
  on conflict do nothing;

  while exists (
    select 1 from public.daily_checkins
    where user_id = auth.uid() and checkin_date = v_day
  ) loop
    v_current := v_current + 1;
    v_day := v_day - 1;
  end loop;

  select coalesce(max(run_length), 0)::integer into v_longest
  from (
    select count(*) as run_length
    from (
      select checkin_date,
        checkin_date - row_number() over (order by checkin_date)::integer as streak_group
      from public.daily_checkins where user_id = auth.uid()
    ) grouped_days
    group by streak_group
  ) streaks;

  return jsonb_build_object(
    'current_streak', v_current,
    'longest_streak', v_longest,
    'checked_in_today', true
  );
end;
$$;

revoke all on function public.record_daily_checkin(date) from public;
grant execute on function public.record_daily_checkin(date) to authenticated;
