create extension if not exists pgcrypto;
create table public.profiles (id uuid primary key references auth.users(id) on delete cascade, display_name text not null check(char_length(display_name) between 1 and 80), created_at timestamptz not null default now());
create table public.couples (id uuid primary key default gen_random_uuid(), relationship_started_on date, created_at timestamptz not null default now());
create table public.couple_members (couple_id uuid not null references public.couples(id) on delete cascade, user_id uuid not null references auth.users(id) on delete cascade, joined_at timestamptz not null default now(), primary key(couple_id,user_id), unique(user_id));
create table public.invites (id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade, code_hash text not null unique, created_by uuid not null references auth.users(id), expires_at timestamptz not null, consumed_by uuid references auth.users(id), consumed_at timestamptz, created_at timestamptz not null default now());
create table public.invite_attempts (id bigint generated always as identity primary key, user_id uuid not null references auth.users(id), attempted_at timestamptz not null default now());
create table public.memories (id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade, title text not null check(char_length(title) between 1 and 120), description text not null default '', happened_on date not null, photo_path text, created_by uuid not null references auth.users(id), created_at timestamptz not null default now());
create table public.events (id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade, title text not null check(char_length(title) between 1 and 120), kind text not null check(kind in ('date','anniversary','special')), starts_at timestamptz not null, created_by uuid not null references auth.users(id), created_at timestamptz not null default now());
create table public.daily_questions (id bigint generated always as identity primary key, text_tr text not null, text_en text not null, publish_on date not null unique);
create table public.question_answers (question_id bigint not null references public.daily_questions(id), couple_id uuid not null references public.couples(id) on delete cascade, user_id uuid not null references auth.users(id) on delete cascade, answer text not null check(char_length(answer) between 1 and 2000), created_at timestamptz not null default now(), primary key(question_id,user_id));

create or replace function public.is_couple_member(target uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from couple_members where couple_id=target and user_id=auth.uid()) $$;
revoke all on function public.is_couple_member(uuid) from public; grant execute on function public.is_couple_member(uuid) to authenticated;
alter table profiles enable row level security; alter table couples enable row level security; alter table couple_members enable row level security; alter table invites enable row level security; alter table invite_attempts enable row level security; alter table memories enable row level security; alter table events enable row level security; alter table daily_questions enable row level security; alter table question_answers enable row level security;
create policy profiles_read on profiles for select to authenticated using(id=auth.uid() or exists(select 1 from couple_members mine join couple_members theirs using(couple_id) where mine.user_id=auth.uid() and theirs.user_id=profiles.id));
create policy profiles_write on profiles for all to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy couples_read on couples for select to authenticated using(is_couple_member(id));
create policy members_read on couple_members for select to authenticated using(is_couple_member(couple_id));
create policy memories_access on memories for all to authenticated using(is_couple_member(couple_id)) with check(is_couple_member(couple_id) and created_by=auth.uid());
create policy events_access on events for all to authenticated using(is_couple_member(couple_id)) with check(is_couple_member(couple_id) and created_by=auth.uid());
create policy questions_read on daily_questions for select to authenticated using(true);
create policy answers_insert on question_answers for insert to authenticated with check(user_id=auth.uid() and is_couple_member(couple_id));
create policy answers_reveal_together on question_answers for select to authenticated using(is_couple_member(couple_id) and (select count(distinct qa.user_id) from question_answers qa where qa.question_id=question_answers.question_id and qa.couple_id=question_answers.couple_id)>=2);

-- Atomically locks and consumes an invite. couple_id is derived server-side.
create or replace function public.consume_partner_invite(raw_code text) returns uuid language plpgsql security definer set search_path=public,extensions as $$
declare inv invites%rowtype; recent_attempts int;
begin
  if auth.uid() is null then raise exception 'authentication_required'; end if;
  select count(*) into recent_attempts from invite_attempts where user_id=auth.uid() and attempted_at>now()-interval '10 minutes';
  if recent_attempts>=8 then raise exception 'rate_limited'; end if;
  insert into invite_attempts(user_id) values(auth.uid());
  select * into inv from invites where code_hash=encode(digest(upper(trim(raw_code)),'sha256'),'hex') and consumed_at is null and expires_at>now() for update;
  if inv.id is null then raise exception 'invalid_invite'; end if;
  if exists(select 1 from couple_members where user_id=auth.uid()) then raise exception 'already_paired'; end if;
  if (select count(*) from couple_members where couple_id=inv.couple_id)>=2 then raise exception 'couple_full'; end if;
  insert into couple_members(couple_id,user_id) values(inv.couple_id,auth.uid());
  update invites set consumed_by=auth.uid(),consumed_at=now() where id=inv.id;
  return inv.couple_id;
end $$;
revoke all on function public.consume_partner_invite(text) from public; grant execute on function public.consume_partner_invite(text) to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('couple-media','couple-media',false,10485760,array['image/jpeg','image/png','image/webp']) on conflict do nothing;
-- Object paths must be {couple_id}/{uuid}.{ext}; bucket remains private.
create policy couple_media_read on storage.objects for select to authenticated using(bucket_id='couple-media' and public.is_couple_member((storage.foldername(name))[1]::uuid));
create policy couple_media_insert on storage.objects for insert to authenticated with check(bucket_id='couple-media' and public.is_couple_member((storage.foldername(name))[1]::uuid));
create policy couple_media_delete on storage.objects for delete to authenticated using(bucket_id='couple-media' and owner_id=auth.uid()::text and public.is_couple_member((storage.foldername(name))[1]::uuid));
alter publication supabase_realtime add table public.memories, public.events, public.question_answers;
