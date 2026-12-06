-- Attach a private shared photo to map memories.
drop function if exists public.add_my_map_memory(
  text, text, text, integer, double precision, double precision, date
);

create function public.add_my_map_memory(
  p_place_name text,
  p_tag text,
  p_note text,
  p_rating integer,
  p_latitude double precision,
  p_longitude double precision,
  p_happened_on date,
  p_photo_path text default null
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
  if p_photo_path is not null
    and p_photo_path not like (v_couple_id::text || '/%') then
    raise exception 'invalid_photo_path';
  end if;
  insert into public.memories(
    couple_id, title, description, happened_on, created_by,
    latitude, longitude, place_name, tag, rating, photo_path
  ) values (
    v_couple_id, trim(p_place_name), trim(coalesce(p_note, '')), p_happened_on,
    auth.uid(), p_latitude, p_longitude, trim(p_place_name), trim(p_tag),
    p_rating, p_photo_path
  ) returning id into v_memory_id;
  return v_memory_id;
end;
$$;

drop function if exists public.get_my_memories();
create function public.get_my_memories()
returns table (
  id uuid, title text, description text, happened_on date,
  vote_count bigint, voted_by_me boolean, latitude double precision,
  longitude double precision, place_name text, tag text, rating smallint,
  photo_path text
)
language sql stable security definer set search_path = public
as $$
  select m.id, m.title, m.description, m.happened_on,
    count(mv.user_id)::bigint, coalesce(bool_or(mv.user_id = auth.uid()), false),
    m.latitude, m.longitude, m.place_name, m.tag, m.rating, m.photo_path
  from public.memories m
  join public.couple_members cm on cm.couple_id = m.couple_id
  left join public.memory_votes mv on mv.memory_id = m.id
  where cm.user_id = auth.uid()
  group by m.id, m.title, m.description, m.happened_on,
    m.latitude, m.longitude, m.place_name, m.tag, m.rating, m.photo_path
  order by m.happened_on desc;
$$;

revoke all on function public.add_my_map_memory(
  text, text, text, integer, double precision, double precision, date, text
) from public;
revoke all on function public.get_my_memories() from public;
grant execute on function public.add_my_map_memory(
  text, text, text, integer, double precision, double precision, date, text
) to authenticated;
grant execute on function public.get_my_memories() to authenticated;
