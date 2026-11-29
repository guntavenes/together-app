-- Return only the authenticated user's server-authorized couple context.
create or replace function public.get_my_couple_context()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'couple_id', membership.couple_id,
    'member_count', (
      select count(*)
      from public.couple_members members
      where members.couple_id = membership.couple_id
    )
  )
  from public.couple_members membership
  where membership.user_id = auth.uid()
  limit 1;
$$;

revoke all on function public.get_my_couple_context() from public;
grant execute on function public.get_my_couple_context() to authenticated;
