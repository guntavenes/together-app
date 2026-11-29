-- Secure, atomic invite creation. Raw codes are returned once and never stored.
create index if not exists invites_created_by_created_at_idx
  on public.invites(created_by, created_at desc);
create index if not exists invite_attempts_user_attempted_at_idx
  on public.invite_attempts(user_id, attempted_at desc);

create or replace function public.create_partner_invite()
returns text
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  target_couple_id uuid;
  member_count integer;
  recent_invites integer;
  raw_code text;
begin
  if auth.uid() is null then
    raise exception 'authentication_required';
  end if;

  -- Serialize pairing operations for this user.
  perform pg_advisory_xact_lock(hashtext(auth.uid()::text));

  select couple_id into target_couple_id
  from public.couple_members
  where user_id = auth.uid();

  if target_couple_id is null then
    insert into public.couples default values returning id into target_couple_id;
    insert into public.couple_members(couple_id, user_id)
    values(target_couple_id, auth.uid());
  end if;

  select count(*) into member_count
  from public.couple_members
  where couple_id = target_couple_id;

  if member_count >= 2 then
    raise exception 'already_paired';
  end if;

  select count(*) into recent_invites
  from public.invites
  where created_by = auth.uid()
    and created_at > now() - interval '10 minutes';

  if recent_invites >= 5 then
    raise exception 'rate_limited';
  end if;

  -- Expire previous codes so only the newest code remains usable.
  update public.invites
  set expires_at = now()
  where created_by = auth.uid()
    and consumed_at is null
    and expires_at > now();

  loop
    raw_code := 'TGR-' || upper(substr(encode(gen_random_bytes(5), 'hex'), 1, 8));
    exit when not exists (
      select 1 from public.invites
      where code_hash = encode(digest(raw_code, 'sha256'), 'hex')
    );
  end loop;

  insert into public.invites(couple_id, code_hash, created_by, expires_at)
  values(
    target_couple_id,
    encode(digest(raw_code, 'sha256'), 'hex'),
    auth.uid(),
    now() + interval '24 hours'
  );

  return raw_code;
end;
$$;

revoke all on function public.create_partner_invite() from public;
grant execute on function public.create_partner_invite() to authenticated;

-- Remove stale rate-limit records without exposing the table to clients.
create or replace function public.cleanup_pairing_attempts()
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.invite_attempts
  where attempted_at < now() - interval '24 hours';
$$;
revoke all on function public.cleanup_pairing_attempts() from public;
