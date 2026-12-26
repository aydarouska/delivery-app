-- =============================================================================
-- One owner account can manage several branches.
--
-- Branches are assigned by an admin (SQL or service role). From the app an
-- owner can still create only their first restaurant.
-- =============================================================================

alter table public.restaurants drop constraint if exists restaurants_owner_id_key;
create index if not exists restaurants_owner_idx on public.restaurants (owner_id);

create or replace function public.has_restaurant()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.restaurants where owner_id = auth.uid());
$$;

revoke execute on function public.has_restaurant() from public, anon;
grant  execute on function public.has_restaurant() to authenticated;

alter policy "restaurants: owner creates one" on public.restaurants
  with check (
    owner_id = auth.uid()
    and public.current_role_is('restaurant')
    and not public.has_restaurant()
  );
