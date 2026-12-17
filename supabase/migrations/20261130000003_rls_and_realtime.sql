-- =============================================================================
-- Row Level Security + column privileges + Realtime publication
-- =============================================================================

alter table public.profiles         enable row level security;
alter table public.restaurants      enable row level security;
alter table public.menu_items       enable row level security;
alter table public.orders           enable row level security;
alter table public.order_items      enable row level security;
alter table public.driver_locations enable row level security;
alter table public.push_tokens      enable row level security;

-- ---------- profiles ----------------------------------------------------------
create policy "profiles: visible to self and order parties"
  on public.profiles for select to authenticated
  using (public.can_view_profile(id));

create policy "profiles: update own"
  on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Users may edit their name/phone but never their role.
revoke insert, update, delete on public.profiles from anon, authenticated;
grant update (full_name, phone) on public.profiles to authenticated;

-- ---------- restaurants (public catalogue) -------------------------------------
create policy "restaurants: public read"
  on public.restaurants for select to anon, authenticated
  using (true);

create policy "restaurants: owner creates one"
  on public.restaurants for insert to authenticated
  with check (owner_id = auth.uid() and public.current_role_is('restaurant'));

create policy "restaurants: owner updates"
  on public.restaurants for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

revoke insert, update, delete on public.restaurants from anon, authenticated;
grant insert (owner_id, name, description, cuisine, image_url, address, lat, lng,
              delivery_fee, min_order, eta_minutes, is_open)
  on public.restaurants to authenticated;
grant update (name, description, cuisine, image_url, address, lat, lng,
              delivery_fee, min_order, eta_minutes, is_open)
  on public.restaurants to authenticated;

-- ---------- menu_items -----------------------------------------------------------
create policy "menu: public read"
  on public.menu_items for select to anon, authenticated
  using (true);

create policy "menu: owner inserts"
  on public.menu_items for insert to authenticated
  with check (public.owns_restaurant(restaurant_id));

create policy "menu: owner updates"
  on public.menu_items for update to authenticated
  using (public.owns_restaurant(restaurant_id))
  with check (public.owns_restaurant(restaurant_id));

create policy "menu: owner deletes"
  on public.menu_items for delete to authenticated
  using (public.owns_restaurant(restaurant_id));

-- ---------- orders (read-only for clients; writes go through RPC) ---------------
create policy "orders: parties can read"
  on public.orders for select to authenticated
  using (
    customer_id = auth.uid()
    or driver_id = auth.uid()
    or (public.owns_restaurant(restaurant_id) and status <> 'pending_payment')
    or (driver_id is null
        and status in ('accepted', 'preparing', 'ready')
        and public.current_role_is('driver'))
  );

revoke insert, update, delete on public.orders from anon, authenticated;
revoke insert, update, delete on public.order_items from anon, authenticated;

-- ---------- order_items (visible when the parent order is visible) --------------
create policy "order_items: follow parent order"
  on public.order_items for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_id));

-- ---------- driver_locations -------------------------------------------------------
create policy "driver_locations: driver and order parties read"
  on public.driver_locations for select to authenticated
  using (
    driver_id = auth.uid()
    or exists (
      select 1 from public.orders o
      where o.id = driver_locations.order_id
        and o.driver_id = driver_locations.driver_id
        and o.status in ('accepted', 'preparing', 'ready', 'picked_up')
        and (o.customer_id = auth.uid() or public.owns_restaurant(o.restaurant_id))
    )
  );

create policy "driver_locations: driver inserts own"
  on public.driver_locations for insert to authenticated
  with check (
    driver_id = auth.uid()
    and public.current_role_is('driver')
    and (order_id is null or exists (
      select 1 from public.orders o where o.id = order_id and o.driver_id = auth.uid()))
  );

create policy "driver_locations: driver updates own"
  on public.driver_locations for update to authenticated
  using (driver_id = auth.uid())
  with check (
    driver_id = auth.uid()
    and (order_id is null or exists (
      select 1 from public.orders o where o.id = order_id and o.driver_id = auth.uid()))
  );

-- ---------- push_tokens ---------------------------------------------------------
create policy "push_tokens: own rows"
  on public.push_tokens for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- ---------- RPC permissions -------------------------------------------------------
revoke execute on function public.place_order(uuid, jsonb, text, double precision, double precision, public.payment_method, text) from public, anon;
revoke execute on function public.update_order_status(uuid, public.order_status) from public, anon;
revoke execute on function public.accept_delivery(uuid) from public, anon;
grant  execute on function public.place_order(uuid, jsonb, text, double precision, double precision, public.payment_method, text) to authenticated;
grant  execute on function public.update_order_status(uuid, public.order_status) to authenticated;
grant  execute on function public.accept_delivery(uuid) to authenticated;

-- ---------- Realtime ---------------------------------------------------------------
-- Realtime respects the RLS policies above, so each user only receives
-- changes to rows they are allowed to see.
alter publication supabase_realtime add table
  public.orders,
  public.driver_locations,
  public.menu_items,
  public.restaurants;
