-- =============================================================================
-- Delivery platform — core schema
-- Tables: profiles, restaurants, menu_items, orders, order_items,
--         driver_locations, push_tokens
-- =============================================================================

create extension if not exists "pgcrypto";

-- ---------- Enums -------------------------------------------------------------
create type public.user_role as enum ('customer', 'driver', 'restaurant');

create type public.order_status as enum (
  'pending_payment', -- online payment not confirmed yet (hidden from restaurant)
  'placed',          -- new order, waiting for the restaurant
  'accepted',        -- restaurant accepted
  'preparing',       -- in the kitchen
  'ready',           -- ready for pickup
  'picked_up',       -- driver on the way
  'delivered',
  'cancelled'
);

create type public.payment_method as enum ('cash', 'stripe', 'paymob');
create type public.payment_status as enum ('unpaid', 'paid', 'failed', 'refunded');

-- ---------- Helpers -------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------- Profiles (1:1 with auth.users) ------------------------------------
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  role        public.user_role not null default 'customer',
  full_name   text not null default '',
  phone       text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create trigger profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Create the profile automatically on sign-up.
-- The app sends {role, full_name, phone} in the sign-up metadata.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  requested_role public.user_role;
begin
  begin
    requested_role := coalesce(new.raw_user_meta_data ->> 'role', 'customer')::public.user_role;
  exception when invalid_text_representation then
    requested_role := 'customer';
  end;

  insert into public.profiles (id, role, full_name, phone)
  values (
    new.id,
    requested_role,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.raw_user_meta_data ->> 'phone'
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------- Restaurants -------------------------------------------------------
create table public.restaurants (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid unique references public.profiles (id) on delete set null,
  name          text not null,
  description   text not null default '',
  cuisine       text,
  image_url     text,
  address       text not null default '',
  lat           double precision not null,
  lng           double precision not null,
  delivery_fee  numeric(10, 2) not null default 15 check (delivery_fee >= 0),
  min_order     numeric(10, 2) not null default 0 check (min_order >= 0),
  eta_minutes   int not null default 30 check (eta_minutes > 0),
  is_open       boolean not null default true,
  rating        numeric(2, 1) not null default 4.5,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create trigger restaurants_updated_at
  before update on public.restaurants
  for each row execute function public.set_updated_at();

-- ---------- Menu ------------------------------------------------------------
create table public.menu_items (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references public.restaurants (id) on delete cascade,
  name           text not null,
  description    text not null default '',
  price          numeric(10, 2) not null check (price >= 0),
  category       text not null default 'أخرى',
  image_url      text,
  is_available   boolean not null default true,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create index menu_items_restaurant_idx on public.menu_items (restaurant_id);

create trigger menu_items_updated_at
  before update on public.menu_items
  for each row execute function public.set_updated_at();

-- ---------- Orders ------------------------------------------------------------
create table public.orders (
  id                uuid primary key default gen_random_uuid(),
  customer_id       uuid not null references public.profiles (id),
  restaurant_id     uuid not null references public.restaurants (id),
  driver_id         uuid references public.profiles (id),
  status            public.order_status not null default 'placed',
  subtotal          numeric(10, 2) not null,
  delivery_fee      numeric(10, 2) not null,
  total             numeric(10, 2) not null,
  payment_method    public.payment_method not null default 'cash',
  payment_status    public.payment_status not null default 'unpaid',
  payment_ref       text,                  -- Stripe PaymentIntent id / Paymob intention id
  delivery_address  text not null,
  delivery_lat      double precision not null,
  delivery_lng      double precision not null,
  notes             text,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

create index orders_customer_idx   on public.orders (customer_id, created_at desc);
create index orders_restaurant_idx on public.orders (restaurant_id, created_at desc);
create index orders_driver_idx     on public.orders (driver_id);
create index orders_status_idx     on public.orders (status) where driver_id is null;

create trigger orders_updated_at
  before update on public.orders
  for each row execute function public.set_updated_at();

create table public.order_items (
  id            uuid primary key default gen_random_uuid(),
  order_id      uuid not null references public.orders (id) on delete cascade,
  menu_item_id  uuid references public.menu_items (id) on delete set null,
  name          text not null,           -- snapshot at order time
  unit_price    numeric(10, 2) not null, -- snapshot at order time
  quantity      int not null check (quantity between 1 and 50)
);

create index order_items_order_idx on public.order_items (order_id);

-- ---------- Live driver location (one row per driver) ----------------------------
create table public.driver_locations (
  driver_id   uuid primary key references public.profiles (id) on delete cascade,
  order_id    uuid references public.orders (id) on delete set null,
  lat         double precision not null,
  lng         double precision not null,
  heading     double precision,
  updated_at  timestamptz not null default now()
);

create index driver_locations_order_idx on public.driver_locations (order_id);

create trigger driver_locations_updated_at
  before update on public.driver_locations
  for each row execute function public.set_updated_at();

-- ---------- Push tokens (FCM) ------------------------------------------------------
create table public.push_tokens (
  token       text primary key,
  user_id     uuid not null references public.profiles (id) on delete cascade,
  platform    text not null default 'android',
  updated_at  timestamptz not null default now()
);

create index push_tokens_user_idx on public.push_tokens (user_id);
