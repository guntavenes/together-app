-- Return the authenticated member's shared profile without exposing arbitrary IDs.
create or replace function public.get_my_couple_profile()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'couple_id', couple.id,
    'user_name', coalesce(me.display_name, 'Together'),
    'partner_name', coalesce(partner_profile.display_name, 'Partner'),
    'relationship_started_on', coalesce(
      couple.relationship_started_on::text,
      couple.created_at::date::text
    )
  )
  from public.couple_members mine
  join public.couples couple on couple.id = mine.couple_id
  left join public.profiles me on me.id = mine.user_id
  left join public.couple_members partner
    on partner.couple_id = mine.couple_id
   and partner.user_id <> mine.user_id
  left join public.profiles partner_profile on partner_profile.id = partner.user_id
  where mine.user_id = auth.uid()
  limit 1;
$$;

revoke all on function public.get_my_couple_profile() from public;
grant execute on function public.get_my_couple_profile() to authenticated;
