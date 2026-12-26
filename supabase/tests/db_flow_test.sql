-- =============================================================================
-- End-to-end database test: full order lifecycle + RLS + permissions.
-- Runs on plain Postgres with a small Supabase stand-in (see run_db_tests.sh).
-- Any failed expectation raises an exception and stops the script.
-- =============================================================================
\set ON_ERROR_STOP 1

-- expect_error(sql): passes only if the statement raises.
create or replace function pg_temp.expect_error(p_sql text, p_label text)
returns void language plpgsql as $$
begin
  execute p_sql;
  raise exception 'EXPECTED FAILURE DID NOT HAPPEN: %', p_label;
exception
  when raise_exception then
    if sqlerrm like 'EXPECTED FAILURE%' then raise; end if;
    raise notice 'ok (blocked): %', p_label;
  when others then
    raise notice 'ok (blocked): %', p_label;
end $$;

create or replace function pg_temp.expect(p_cond boolean, p_label text)
returns void language plpgsql as $$
begin
  if p_cond is not true then raise exception 'ASSERTION FAILED: %', p_label; end if;
  raise notice 'ok: %', p_label;
end $$;

create or replace function pg_temp.as_user(p_id uuid)
returns void language sql as $$
  select set_config('request.jwt.claim.sub', p_id::text, false);
$$;

grant execute on all functions in schema pg_temp to authenticated, service_role;

-- ---------- fixtures ----------
insert into auth.users (id, email, raw_user_meta_data) values
 ('aaaaaaaa-0000-0000-0000-000000000001','c@x','{"role":"customer","full_name":"Customer"}'),
 ('aaaaaaaa-0000-0000-0000-000000000002','d@x','{"role":"driver","full_name":"Driver"}'),
 ('aaaaaaaa-0000-0000-0000-000000000003','r@x','{"role":"restaurant","full_name":"Owner"}'),
 ('aaaaaaaa-0000-0000-0000-000000000004','e@x','{"role":"hacker"}'),
 ('aaaaaaaa-0000-0000-0000-000000000005','d2@x','{"role":"driver","full_name":"Driver 2"}');
update restaurants set owner_id = 'aaaaaaaa-0000-0000-0000-000000000003'
where id = '11111111-1111-1111-1111-111111111111';

select pg_temp.expect((select role from profiles where id='aaaaaaaa-0000-0000-0000-000000000004') = 'customer',
  'unknown sign-up role falls back to customer');

set role authenticated;

-- ---------- customer places a cash order ----------
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000001');
select id as order_id from place_order(
  '11111111-1111-1111-1111-111111111111',
  (select jsonb_agg(jsonb_build_object('menu_item_id', id, 'quantity', 2))
     from (select id from menu_items where restaurant_id='11111111-1111-1111-1111-111111111111' order by price desc limit 2) s),
  'Zamalek', 30.05, 31.23, 'cash', null) \gset

select pg_temp.expect((select status from orders where id=:'order_id') = 'placed', 'cash order starts as placed');
select pg_temp.expect((select total = subtotal + delivery_fee from orders where id=:'order_id'), 'total computed server-side');
select pg_temp.expect((select subtotal from orders where id=:'order_id') =
  (select sum(unit_price*quantity) from order_items where order_id=:'order_id'), 'subtotal = sum of items');
select pg_temp.expect_error($$update orders set total = 1$$, 'customer cannot edit orders');
select pg_temp.expect_error($$update profiles set role='driver' where id=auth.uid()$$, 'customer cannot change role');
select pg_temp.expect_error($$select place_order('11111111-1111-1111-1111-111111111111','[{"menu_item_id":"00000000-0000-0000-0000-000000000000","quantity":1}]','a',1,1,'cash',null)$$,
  'item from another menu rejected');
select pg_temp.expect_error(format($$select place_order('11111111-1111-1111-1111-111111111111','[{"menu_item_id":"%s","quantity":1}]','a',1,1,'cash',null)$$,
  (select id from menu_items where restaurant_id='11111111-1111-1111-1111-111111111111' order by price limit 1)),
  'minimum order enforced');

-- ---------- driver cannot see/claim before restaurant accepts ----------
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000002');
select pg_temp.expect((select count(*) from orders) = 0, 'driver sees nothing before acceptance');
select pg_temp.expect_error(format($$select accept_delivery(%L)$$, :'order_id'), 'driver cannot claim a placed order');

-- ---------- restaurant flow ----------
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000003');
select pg_temp.expect((select count(*) from orders) = 1, 'restaurant sees its order');
select update_order_status(:'order_id', 'accepted');
select pg_temp.expect_error(format($$select update_order_status(%L,'delivered')$$, :'order_id'), 'restaurant cannot skip to delivered');
select update_order_status(:'order_id', 'preparing');

-- ---------- driver claims (atomic) ----------
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000002');
select pg_temp.expect((select count(*) from orders) = 1, 'driver sees available order');
select accept_delivery(:'order_id');
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000005');
select pg_temp.expect_error(format($$select accept_delivery(%L)$$, :'order_id'), 'second driver cannot claim');
select pg_temp.expect((select count(*) from orders) = 0, 'claimed order disappears for other drivers');

select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000002');
select pg_temp.expect_error(format($$select update_order_status(%L,'picked_up')$$, :'order_id'), 'driver cannot pick up before ready');
insert into driver_locations (driver_id, order_id, lat, lng) values (auth.uid(), :'order_id', 30.06, 31.22);

select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000005');
select pg_temp.expect_error(format($$insert into driver_locations (driver_id, order_id, lat, lng) values (auth.uid(), %L, 1, 1)$$, :'order_id'),
  'other driver cannot attach location to this order');
select pg_temp.expect((select count(*) from driver_locations) = 0, 'other driver cannot see location');

select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000003');
select update_order_status(:'order_id', 'ready');
select pg_temp.expect((select count(*) from driver_locations) = 1, 'restaurant sees driver location');

select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000001');
select pg_temp.expect((select count(*) from driver_locations) = 1, 'customer sees driver location');
select pg_temp.expect((select full_name from profiles where id='aaaaaaaa-0000-0000-0000-000000000002') = 'Driver',
  'customer sees assigned driver name');
select pg_temp.expect((select count(*) from profiles where id='aaaaaaaa-0000-0000-0000-000000000005') = 0,
  'customer cannot see unrelated profiles');

select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000002');
select update_order_status(:'order_id', 'picked_up');
select update_order_status(:'order_id', 'delivered');
select pg_temp.expect((select payment_status from orders where id=:'order_id') = 'paid', 'cash marked paid on delivery');
select pg_temp.expect((select order_id is null from driver_locations where driver_id=auth.uid()), 'location detached after delivery');

-- ---------- online payment ----------
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000001');
select id as online_id from place_order(
  '11111111-1111-1111-1111-111111111111',
  (select jsonb_agg(jsonb_build_object('menu_item_id', id, 'quantity', 1))
     from (select id from menu_items where restaurant_id='11111111-1111-1111-1111-111111111111' and price > 200) s),
  'Zamalek', 30.05, 31.23, 'paymob', null) \gset
select pg_temp.expect((select status from orders where id=:'online_id') = 'pending_payment', 'online order waits for payment');
select pg_temp.expect_error(format($$select confirm_payment(%L,'paymob','x',true)$$, :'online_id'), 'customer cannot confirm payment');

select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000003');
select pg_temp.expect((select count(*) from orders where id=:'online_id') = 0, 'restaurant does not see unpaid order');

reset role;
set role service_role;
select pg_temp.expect_error(format($$select confirm_payment(%L,'stripe','x',true)$$, :'online_id'), 'provider mismatch rejected');
select confirm_payment(:'online_id', 'paymob', 'txn_1', true);
select confirm_payment(:'online_id', 'paymob', 'txn_1', true); -- idempotent
reset role;
set role authenticated;

select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000003');
select pg_temp.expect((select status from orders where id=:'online_id') = 'placed', 'paid order becomes placed and visible');

-- ---------- menu & restaurant permissions ----------
insert into menu_items (restaurant_id, name, price) values ('11111111-1111-1111-1111-111111111111', 'New', 10);
select pg_temp.expect_error($$insert into menu_items (restaurant_id, name, price) values ('22222222-2222-2222-2222-222222222222','x',10)$$,
  'owner cannot edit another restaurant menu');
select pg_temp.expect_error($$update restaurants set rating = 5 where owner_id = auth.uid()$$, 'owner cannot change rating');

select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000001');
select pg_temp.expect_error($$insert into restaurants (owner_id, name, lat, lng) values (auth.uid(), 'Fake', 1, 1)$$,
  'customers cannot create restaurants');

-- ---------- one owner, several branches ----------
reset role;
update restaurants set owner_id = 'aaaaaaaa-0000-0000-0000-000000000003' where name like 'KFC - %';
set role authenticated;
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000003');
select pg_temp.expect((select count(*) from restaurants where owner_id = auth.uid()) = 3, 'owner manages several branches');
update menu_items set is_available = false
  where restaurant_id = (select id from restaurants where name = 'KFC - Sol') and name = 'Fries';
select pg_temp.expect((select not is_available from menu_items m join restaurants r on r.id = m.restaurant_id
  where r.name = 'KFC - Sol' and m.name = 'Fries'), 'owner edits the menu of a second branch');
select pg_temp.expect_error($$insert into restaurants (owner_id, name, lat, lng) values (auth.uid(), 'Second', 1, 1)$$,
  'owner cannot create a second restaurant from the app');

reset role;
