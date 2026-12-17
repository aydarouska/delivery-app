-- =============================================================================
-- Business logic as Postgres functions (RPC).
-- Clients never insert/update orders directly: prices are computed here,
-- and every status change is validated against the caller's role.
-- =============================================================================

-- ---------- Role helpers (security definer → no RLS recursion) ----------------
create or replace function public.current_role_is(p_role public.user_role)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles where id = auth.uid() and role = p_role
  );
$$;

create or replace function public.owns_restaurant(p_restaurant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.restaurants
    where id = p_restaurant_id and owner_id = auth.uid()
  );
$$;

-- A profile is visible to: its owner, and the other parties of a shared order
-- (customer ↔ driver ↔ restaurant owner) so names/phones can be shown.
create or replace function public.can_view_profile(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select p_profile_id = auth.uid()
    or exists (
      select 1
      from public.orders o
      left join public.restaurants r on r.id = o.restaurant_id
      where (o.customer_id = p_profile_id or o.driver_id = p_profile_id)
        and (o.customer_id = auth.uid()
             or o.driver_id = auth.uid()
             or r.owner_id = auth.uid())
    );
$$;

-- ---------- place_order ----------------------------------------------------------
-- p_items: [{"menu_item_id": "...", "quantity": 2}, ...]
create or replace function public.place_order(
  p_restaurant_id    uuid,
  p_items            jsonb,
  p_delivery_address text,
  p_delivery_lat     double precision,
  p_delivery_lng     double precision,
  p_payment_method   public.payment_method default 'cash',
  p_notes            text default null
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_restaurant public.restaurants;
  v_order      public.orders;
  v_subtotal   numeric(10, 2) := 0;
  v_item       jsonb;
  v_menu       public.menu_items;
  v_qty        int;
begin
  if auth.uid() is null or not public.current_role_is('customer') then
    raise exception 'Only customers can place orders' using errcode = '42501';
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'السلة فاضية';
  end if;

  select * into v_restaurant from public.restaurants where id = p_restaurant_id;
  if not found then
    raise exception 'المطعم غير موجود';
  end if;
  if not v_restaurant.is_open then
    raise exception 'المطعم مقفول دلوقتي';
  end if;

  insert into public.orders (
    customer_id, restaurant_id, status, subtotal, delivery_fee, total,
    payment_method, delivery_address, delivery_lat, delivery_lng, notes
  ) values (
    auth.uid(), p_restaurant_id,
    case when p_payment_method = 'cash' then 'placed' else 'pending_payment' end::public.order_status,
    0, v_restaurant.delivery_fee, 0,
    p_payment_method, p_delivery_address, p_delivery_lat, p_delivery_lng, p_notes
  )
  returning * into v_order;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := coalesce((v_item ->> 'quantity')::int, 0);
    if v_qty < 1 or v_qty > 50 then
      raise exception 'كمية غير صحيحة';
    end if;

    select * into v_menu
    from public.menu_items
    where id = (v_item ->> 'menu_item_id')::uuid
      and restaurant_id = p_restaurant_id;

    if not found then
      raise exception 'صنف غير موجود في منيو المطعم';
    end if;
    if not v_menu.is_available then
      raise exception 'الصنف "%" مش متاح دلوقتي', v_menu.name;
    end if;

    insert into public.order_items (order_id, menu_item_id, name, unit_price, quantity)
    values (v_order.id, v_menu.id, v_menu.name, v_menu.price, v_qty);

    v_subtotal := v_subtotal + v_menu.price * v_qty;
  end loop;

  if v_subtotal < v_restaurant.min_order then
    raise exception 'أقل طلب من المطعم ده %', v_restaurant.min_order;
  end if;

  update public.orders
  set subtotal = v_subtotal,
      total    = v_subtotal + v_restaurant.delivery_fee
  where id = v_order.id
  returning * into v_order;

  return v_order;
end;
$$;

-- ---------- update_order_status ------------------------------------------------------
-- Allowed transitions per role:
--   restaurant owner : placed→accepted|cancelled, accepted→preparing|cancelled, preparing→ready
--   assigned driver  : ready→picked_up, picked_up→delivered
--   customer         : pending_payment|placed → cancelled
create or replace function public.update_order_status(
  p_order_id uuid,
  p_status   public.order_status
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order   public.orders;
  v_allowed boolean := false;
begin
  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'الطلب غير موجود';
  end if;

  if public.owns_restaurant(v_order.restaurant_id) then
    v_allowed :=
         (v_order.status = 'placed'    and p_status in ('accepted', 'cancelled'))
      or (v_order.status = 'accepted'  and p_status in ('preparing', 'cancelled'))
      or (v_order.status = 'preparing' and p_status = 'ready');
  end if;

  if not v_allowed and v_order.driver_id = auth.uid() then
    v_allowed :=
         (v_order.status = 'ready'     and p_status = 'picked_up')
      or (v_order.status = 'picked_up' and p_status = 'delivered');
  end if;

  if not v_allowed and v_order.customer_id = auth.uid() then
    v_allowed := v_order.status in ('pending_payment', 'placed') and p_status = 'cancelled';
  end if;

  if not v_allowed then
    raise exception 'مش مسموح تغيّر الطلب من % إلى %', v_order.status, p_status
      using errcode = '42501';
  end if;

  update public.orders
  set status = p_status,
      -- cash is collected on delivery
      payment_status = case
        when p_status = 'delivered' and payment_method = 'cash' then 'paid'::public.payment_status
        else payment_status
      end
  where id = p_order_id
  returning * into v_order;

  -- Delivery finished: detach the driver's live location from the order.
  if p_status in ('delivered', 'cancelled') and v_order.driver_id is not null then
    update public.driver_locations
    set order_id = null
    where driver_id = v_order.driver_id and order_id = v_order.id;
  end if;

  return v_order;
end;
$$;

-- ---------- accept_delivery (driver claims an order) ----------------------------------
create or replace function public.accept_delivery(p_order_id uuid)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders;
begin
  if not public.current_role_is('driver') then
    raise exception 'Only drivers can accept deliveries' using errcode = '42501';
  end if;

  if exists (
    select 1 from public.orders
    where driver_id = auth.uid()
      and status in ('accepted', 'preparing', 'ready', 'picked_up')
  ) then
    raise exception 'خلّص التوصيلة الحالية الأول';
  end if;

  -- Atomic claim: only one driver can win.
  update public.orders
  set driver_id = auth.uid()
  where id = p_order_id
    and driver_id is null
    and status in ('accepted', 'preparing', 'ready')
  returning * into v_order;

  if not found then
    raise exception 'الطلب ده اتاخد أو مبقاش متاح';
  end if;

  return v_order;
end;
$$;

-- ---------- confirm_payment (called only by payment webhooks) --------------------------
-- Idempotent: safe to call several times for the same order.
create or replace function public.confirm_payment(
  p_order_id    uuid,
  p_provider    public.payment_method,
  p_payment_ref text,
  p_success     boolean
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders;
begin
  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'order % not found', p_order_id;
  end if;

  if v_order.payment_method <> p_provider then
    raise exception 'payment provider mismatch for order %', p_order_id;
  end if;

  if v_order.payment_status = 'paid' then
    return v_order; -- already processed
  end if;

  update public.orders
  set payment_status = case when p_success then 'paid' else 'failed' end::public.payment_status,
      payment_ref    = coalesce(p_payment_ref, payment_ref),
      status         = case
                         when p_success and status = 'pending_payment' then 'placed'::public.order_status
                         else status
                       end
  where id = p_order_id
  returning * into v_order;

  return v_order;
end;
$$;

-- Webhooks run with the service role; nobody else may confirm payments.
revoke execute on function public.confirm_payment(uuid, public.payment_method, text, boolean) from public, anon, authenticated;
grant  execute on function public.confirm_payment(uuid, public.payment_method, text, boolean) to service_role;

-- Payment details stored by Edge Functions (service role) only.
create or replace function public.set_payment_ref(p_order_id uuid, p_payment_ref text)
returns void
language sql
security definer
set search_path = public
as $$
  update public.orders set payment_ref = p_payment_ref where id = p_order_id;
$$;

revoke execute on function public.set_payment_ref(uuid, text) from public, anon, authenticated;
grant  execute on function public.set_payment_ref(uuid, text) to service_role;
