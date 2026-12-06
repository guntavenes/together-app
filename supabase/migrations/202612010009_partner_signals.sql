-- Lightweight affection signals shared privately inside a couple.
create table if not exists public.partner_signals (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('heart', 'thinking', 'missing')),
  created_at timestamptz not null default now(),
  read_at timestamptz
);

alter table public.partner_signals enable row level security;
drop policy if exists partner_signals_read on public.partner_signals;
create policy partner_signals_read on public.partner_signals
for select to authenticated using (public.is_couple_member(couple_id));

create or replace function public.send_partner_signal(p_kind text)
returns uuid
language plpgsql security definer set search_path = public
as $$
declare
  v_couple_id uuid;
  v_signal_id uuid;
begin
  if p_kind not in ('heart', 'thinking', 'missing') then
    raise exception 'invalid_signal_kind';
  end if;
  select couple_id into v_couple_id
  from public.couple_members where user_id = auth.uid() limit 1;
  if v_couple_id is null then raise exception 'couple_not_found'; end if;
  if exists (
    select 1 from public.partner_signals
    where sender_id = auth.uid() and created_at > now() - interval '5 seconds'
  ) then raise exception 'signal_too_fast'; end if;
  insert into public.partner_signals(couple_id, sender_id, kind)
  values (v_couple_id, auth.uid(), p_kind)
  returning id into v_signal_id;
  return v_signal_id;
end;
$$;

create or replace function public.get_my_partner_signals()
returns table (
  id uuid, kind text, sender_name text, created_at timestamptz, is_read boolean
)
language sql stable security definer set search_path = public
as $$
  select ps.id, ps.kind, coalesce(p.display_name, 'Partnerin'), ps.created_at,
    ps.read_at is not null
  from public.partner_signals ps
  left join public.profiles p on p.id = ps.sender_id
  join public.couple_members cm on cm.couple_id = ps.couple_id
  where cm.user_id = auth.uid() and ps.sender_id <> auth.uid()
  order by ps.created_at desc
  limit 30;
$$;

create or replace function public.mark_partner_signals_read()
returns void
language plpgsql security definer set search_path = public
as $$
begin
  update public.partner_signals ps set read_at = now()
  where ps.sender_id <> auth.uid() and ps.read_at is null
    and exists (
      select 1 from public.couple_members cm
      where cm.couple_id = ps.couple_id and cm.user_id = auth.uid()
    );
end;
$$;

do $$ begin
  alter publication supabase_realtime add table public.partner_signals;
exception when duplicate_object then null;
end $$;

revoke all on function public.send_partner_signal(text) from public;
revoke all on function public.get_my_partner_signals() from public;
revoke all on function public.mark_partner_signals_read() from public;
grant execute on function public.send_partner_signal(text) to authenticated;
grant execute on function public.get_my_partner_signals() to authenticated;
grant execute on function public.mark_partner_signals_read() to authenticated;
