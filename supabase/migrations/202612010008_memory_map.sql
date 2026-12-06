-- Map-based shared memories. Existing memories remain valid and visible in data.
alter table public.memories add column if not exists latitude double precision;
alter table public.memories add column if not exists longitude double precision;
alter table public.memories add column if not exists place_name text;
alter table public.memories add column if not exists tag text;
alter table public.memories add column if not exists rating smallint;

alter table public.memories drop constraint if exists memories_latitude_check;
alter table public.memories add constraint memories_latitude_check
  check (latitude is null or latitude between -90 and 90);
alter table public.memories drop constraint if exists memories_longitude_check;
alter table public.memories add constraint memories_longitude_check
  check (longitude is null or longitude between -180 and 180);
alter table public.memories drop constraint if exists memories_rating_check;
alter table public.memories add constraint memories_rating_check
  check (rating is null or rating between 1 and 10);
alter table public.memories drop constraint if exists memories_tag_check;
alter table public.memories add constraint memories_tag_check
  check (tag is null or char_length(tag) between 1 and 60);

create or replace function public.add_my_map_memory(
  p_place_name text,
  p_tag text,
  p_note text,
  p_rating integer,
  p_latitude double precision,
  p_longitude double precision,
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
  if length(trim(p_place_name)) < 2 or length(trim(p_place_name)) > 120 then
    raise exception 'invalid_place_name';
  end if;
  if length(trim(p_tag)) < 2 or length(trim(p_tag)) > 60 then
    raise exception 'invalid_memory_tag';
  end if;
  if length(coalesce(p_note, '')) > 1000 then raise exception 'memory_note_too_long'; end if;
  if p_rating not between 1 and 10 then raise exception 'invalid_rating'; end if;
  if p_latitude not between -90 and 90 or p_longitude not between -180 and 180 then
    raise exception 'invalid_coordinates';
  end if;

  insert into public.memories(
    couple_id, title, description, happened_on, created_by,
    latitude, longitude, place_name, tag, rating
  ) values (
    v_couple_id, trim(p_place_name), trim(coalesce(p_note, '')), p_happened_on, auth.uid(),
    p_latitude, p_longitude, trim(p_place_name), trim(p_tag), p_rating
  ) returning id into v_memory_id;
  return v_memory_id;
end;
$$;

drop function if exists public.get_my_memories();
create function public.get_my_memories()
returns table (
  id uuid, title text, description text, happened_on date,
  vote_count bigint, voted_by_me boolean, latitude double precision,
  longitude double precision, place_name text, tag text, rating smallint
)
language sql stable security definer set search_path = public
as $$
  select m.id, m.title, m.description, m.happened_on,
    count(mv.user_id)::bigint, coalesce(bool_or(mv.user_id = auth.uid()), false),
    m.latitude, m.longitude, m.place_name, m.tag, m.rating
  from public.memories m
  join public.couple_members cm on cm.couple_id = m.couple_id
  left join public.memory_votes mv on mv.memory_id = m.id
  where cm.user_id = auth.uid()
  group by m.id, m.title, m.description, m.happened_on,
    m.latitude, m.longitude, m.place_name, m.tag, m.rating
  order by m.happened_on desc;
$$;

revoke all on function public.add_my_map_memory(text, text, text, integer, double precision, double precision, date) from public;
revoke all on function public.get_my_memories() from public;
grant execute on function public.add_my_map_memory(text, text, text, integer, double precision, double precision, date) to authenticated;
grant execute on function public.get_my_memories() to authenticated;
