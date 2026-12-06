-- Server-time-gated private messages for a user's partner.
create table if not exists public.future_messages (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  recipient_id uuid not null references auth.users(id) on delete cascade,
  message text not null check (char_length(message) between 1 and 2000),
  unlock_at timestamptz not null,
  opened_at timestamptz,
  created_at timestamptz not null default now(),
  check (sender_id <> recipient_id)
);

alter table public.future_messages enable row level security;
revoke all on table public.future_messages from anon, authenticated;

create or replace function public.create_future_message(
  p_message text,
  p_unlock_at timestamptz
) returns uuid
language plpgsql security definer set search_path = public
as $$
declare
  v_couple_id uuid;
  v_recipient_id uuid;
  v_id uuid;
begin
  select mine.couple_id, partner.user_id into v_couple_id, v_recipient_id
  from public.couple_members mine
  join public.couple_members partner on partner.couple_id = mine.couple_id
    and partner.user_id <> mine.user_id
  where mine.user_id = auth.uid()
  limit 1;
  if v_couple_id is null or v_recipient_id is null then
    raise exception 'partner_not_found';
  end if;
  if length(trim(p_message)) < 1 or length(trim(p_message)) > 2000 then
    raise exception 'invalid_message';
  end if;
  if p_unlock_at < now() + interval '1 minute' then
    raise exception 'unlock_time_too_soon';
  end if;
  if p_unlock_at > now() + interval '5 years' then
    raise exception 'unlock_time_too_far';
  end if;
  insert into public.future_messages(
    couple_id, sender_id, recipient_id, message, unlock_at
  ) values (
    v_couple_id, auth.uid(), v_recipient_id, trim(p_message), p_unlock_at
  ) returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.get_my_future_messages()
returns table (
  id uuid,
  sender_name text,
  unlock_at timestamptz,
  opened_at timestamptz,
  is_unlocked boolean,
  message text
)
language sql stable security definer set search_path = public
as $$
  select fm.id,
    coalesce(p.display_name, 'Partnerin') as sender_name,
    fm.unlock_at,
    fm.opened_at,
    fm.unlock_at <= now() as is_unlocked,
    case when fm.unlock_at <= now() then fm.message else null end as message
  from public.future_messages fm
  left join public.profiles p on p.id = fm.sender_id
  where fm.recipient_id = auth.uid()
  order by fm.unlock_at desc
  limit 50;
$$;

create or replace function public.open_future_message(p_message_id uuid)
returns text
language plpgsql security definer set search_path = public
as $$
declare
  v_message text;
begin
  select message into v_message
  from public.future_messages
  where id = p_message_id
    and recipient_id = auth.uid()
    and unlock_at <= now();
  if v_message is null then raise exception 'message_locked_or_not_found'; end if;
  update public.future_messages set opened_at = coalesce(opened_at, now())
  where id = p_message_id and recipient_id = auth.uid();
  return v_message;
end;
$$;

revoke all on function public.create_future_message(text, timestamptz) from public;
revoke all on function public.get_my_future_messages() from public;
revoke all on function public.open_future_message(uuid) from public;
grant execute on function public.create_future_message(text, timestamptz) to authenticated;
grant execute on function public.get_my_future_messages() to authenticated;
grant execute on function public.open_future_message(uuid) to authenticated;
