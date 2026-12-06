-- Safe, couple-scoped writes and memory voting.

create table if not exists public.memory_votes (
  memory_id uuid not null references public.memories(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (memory_id, user_id)
);

alter table public.memory_votes enable row level security;

drop policy if exists memory_votes_read on public.memory_votes;
create policy memory_votes_read on public.memory_votes
for select to authenticated
using (
  exists (
    select 1 from public.memories m
    where m.id = memory_id and public.is_couple_member(m.couple_id)
  )
);

create or replace function public.add_my_memory(
  p_title text,
  p_description text default '',
  p_happened_on date default current_date
) returns uuid
language plpgsql security definer set search_path = public
as $$
declare
  v_couple_id uuid;
  v_memory_id uuid;
begin
  select couple_id into v_couple_id
  from public.couple_members where user_id = auth.uid() limit 1;
  if v_couple_id is null then raise exception 'couple_not_found'; end if;
  if length(trim(p_title)) < 2 or length(trim(p_title)) > 120 then
    raise exception 'invalid_memory_title';
  end if;
  if length(coalesce(p_description, '')) > 2000 then
    raise exception 'memory_description_too_long';
  end if;
  insert into public.memories(couple_id, title, description, happened_on, created_by)
  values (v_couple_id, trim(p_title), trim(coalesce(p_description, '')), p_happened_on, auth.uid())
  returning id into v_memory_id;
  return v_memory_id;
end;
$$;

create or replace function public.add_my_event(
  p_title text,
  p_kind text default 'date',
  p_starts_at timestamptz default (now() + interval '7 days')
) returns uuid
language plpgsql security definer set search_path = public
as $$
declare
  v_couple_id uuid;
  v_event_id uuid;
begin
  select couple_id into v_couple_id
  from public.couple_members where user_id = auth.uid() limit 1;
  if v_couple_id is null then raise exception 'couple_not_found'; end if;
  if length(trim(p_title)) < 2 or length(trim(p_title)) > 120 then
    raise exception 'invalid_event_title';
  end if;
  insert into public.events(couple_id, title, kind, starts_at, created_by)
  values (v_couple_id, trim(p_title), coalesce(nullif(trim(p_kind), ''), 'date'), p_starts_at, auth.uid())
  returning id into v_event_id;
  return v_event_id;
end;
$$;

create or replace function public.toggle_memory_vote(p_memory_id uuid)
returns boolean
language plpgsql security definer set search_path = public
as $$
declare
  v_couple_id uuid;
begin
  select m.couple_id into v_couple_id
  from public.memories m
  join public.couple_members cm on cm.couple_id = m.couple_id
  where m.id = p_memory_id and cm.user_id = auth.uid();
  if v_couple_id is null then raise exception 'memory_not_found'; end if;

  if exists(select 1 from public.memory_votes where memory_id = p_memory_id and user_id = auth.uid()) then
    delete from public.memory_votes where memory_id = p_memory_id and user_id = auth.uid();
    return false;
  end if;
  insert into public.memory_votes(memory_id, user_id) values (p_memory_id, auth.uid());
  return true;
end;
$$;

create or replace function public.save_my_daily_answer(p_answer text)
returns bigint
language plpgsql security definer set search_path = public
as $$
declare
  v_couple_id uuid;
  v_question_id bigint;
begin
  select couple_id into v_couple_id
  from public.couple_members where user_id = auth.uid() limit 1;
  if v_couple_id is null then raise exception 'couple_not_found'; end if;
  if length(trim(p_answer)) < 3 or length(trim(p_answer)) > 2000 then
    raise exception 'invalid_answer';
  end if;
  insert into public.daily_questions(text_tr, text_en, publish_on)
  values ('Bende en çok hangi özelliğimi seviyorsun ve neden?',
          'What quality do you love most about me, and why?', current_date)
  on conflict (publish_on) do nothing;
  select id into v_question_id from public.daily_questions where publish_on = current_date;
  insert into public.question_answers(question_id, couple_id, user_id, answer)
  values (v_question_id, v_couple_id, auth.uid(), trim(p_answer))
  on conflict (question_id, user_id)
  do update set answer = excluded.answer, created_at = now();
  return v_question_id;
end;
$$;

drop function if exists public.get_my_memories();
create function public.get_my_memories()
returns table (
  id uuid, title text, description text, happened_on date,
  vote_count bigint, voted_by_me boolean
)
language sql stable security definer set search_path = public
as $$
  select m.id, m.title, m.description, m.happened_on,
    count(mv.user_id)::bigint as vote_count,
    bool_or(mv.user_id = auth.uid()) as voted_by_me
  from public.memories m
  join public.couple_members cm on cm.couple_id = m.couple_id
  left join public.memory_votes mv on mv.memory_id = m.id
  where cm.user_id = auth.uid()
  group by m.id, m.title, m.description, m.happened_on
  order by count(mv.user_id) desc, m.happened_on desc;
$$;

revoke all on function public.add_my_memory(text, text, date) from public;
revoke all on function public.add_my_event(text, text, timestamptz) from public;
revoke all on function public.toggle_memory_vote(uuid) from public;
revoke all on function public.save_my_daily_answer(text) from public;
revoke all on function public.get_my_memories() from public;
grant execute on function public.add_my_memory(text, text, date) to authenticated;
grant execute on function public.add_my_event(text, text, timestamptz) to authenticated;
grant execute on function public.toggle_memory_vote(uuid) to authenticated;
grant execute on function public.save_my_daily_answer(text) to authenticated;
grant execute on function public.get_my_memories() to authenticated;
