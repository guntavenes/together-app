-- RLS-safe read functions scoped exclusively to the authenticated user's couple.
create or replace function public.get_my_events()
returns table(id uuid, title text, kind text, starts_at timestamptz)
language sql
stable
security definer
set search_path = public
as $$
  select event.id, event.title, event.kind, event.starts_at
  from public.couple_members membership
  join public.events event on event.couple_id = membership.couple_id
  where membership.user_id = auth.uid()
  order by event.starts_at;
$$;

create or replace function public.get_my_memories()
returns table(id uuid, title text, description text, happened_on date)
language sql
stable
security definer
set search_path = public
as $$
  select memory.id, memory.title, memory.description, memory.happened_on
  from public.couple_members membership
  join public.memories memory on memory.couple_id = membership.couple_id
  where membership.user_id = auth.uid()
  order by memory.happened_on desc;
$$;

revoke all on function public.get_my_events() from public;
revoke all on function public.get_my_memories() from public;
grant execute on function public.get_my_events() to authenticated;
grant execute on function public.get_my_memories() to authenticated;
