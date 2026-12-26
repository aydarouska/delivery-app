-- =============================================================================
-- Demo data: 15 popular restaurants, cafes and supermarkets in Madrid with 10
-- items each, so a visitor can order right away. Prices are in euros.
-- `scripts/seed_users.mjs` creates the demo users and links the owner.
--
-- For demonstration only. Menus are short samples with approximate prices, the
-- map points are district-level, and the brand names belong to their owners.
-- Photos are links to generic food pictures, so nothing heavy is stored.
-- Safe to run more than once.
-- =============================================================================

create temp table demo_chain (
  chain text, cuisine text, description text, delivery_fee numeric,
  min_order numeric, eta_minutes int, image_url text
);
insert into demo_chain values
  ('kfc', 'Fried chicken', 'Crispy fried chicken, burgers and buckets', 2.49, 10, 30,
   'https://images.unsplash.com/photo-1626645738196-c2a7c87a8f58?w=500&q=60'),
  ('mcd', 'Burgers', 'Burgers, fries and desserts', 1.99, 8, 25,
   'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=500&q=60'),
  ('goiko', 'Burgers', 'Gourmet burgers with a Venezuelan touch', 2.99, 12, 35,
   'https://images.unsplash.com/photo-1550547660-d9450f859349?w=500&q=60'),
  ('tele', 'Pizza', 'Freshly baked pizza, made to order', 1.99, 12, 35,
   'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=500&q=60'),
  ('cien', 'Sandwiches', 'Small crusty rolls with many fillings', 1.99, 8, 25,
   'https://images.unsplash.com/photo-1539252554453-80ab65ce3586?w=500&q=60'),
  ('rodilla', 'Sandwiches', 'Soft Madrid sandwiches since 1939', 1.99, 8, 25,
   'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=500&q=60'),
  ('sbux', 'Cafe', 'Coffee, Frappuccino and fresh bakery', 1.99, 6, 20,
   'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=500&q=60'),
  ('dunkin', 'Cafe', 'Donuts, coffee and breakfast', 1.99, 6, 20,
   'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=500&q=60'),
  ('gines', 'Cafe', 'Famous chocolate and churros since 1894', 2.49, 8, 25,
   'https://images.unsplash.com/photo-1624371414361-e670edf4898d?w=500&q=60'),
  ('manolo', 'Cafe', 'Mini croissants baked through the day', 1.99, 8, 25,
   'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=500&q=60'),
  ('merc', 'Supermarket', 'Groceries, dairy and fresh produce', 3.99, 20, 45,
   'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&q=60'),
  ('ahorra', 'Supermarket', 'Madrid supermarket with fresh food counters', 3.49, 20, 45,
   'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=500&q=60');

create temp table demo_branch (chain text, name text, address text, lat float8, lng float8);
insert into demo_branch values
  ('kfc', 'KFC - Sol', 'Puerta del Sol area, Centro', 40.4172, -3.703),
  ('kfc', 'KFC - Cuatro Caminos', 'Cuatro Caminos area, Tetuán', 40.447, -3.704),
  ('mcd', 'McDonald''s - Gran Vía', 'Gran Vía, Centro', 40.4203, -3.7058),
  ('goiko', 'Goiko - Chueca', 'Chueca area, Centro', 40.4227, -3.6975),
  ('tele', 'Telepizza - Argüelles', 'Argüelles area, Moncloa', 40.43, -3.716),
  ('cien', '100 Montaditos - La Latina', 'La Latina area, Centro', 40.411, -3.711),
  ('rodilla', 'Rodilla - Goya', 'Calle de Goya, Salamanca', 40.425, -3.676),
  ('sbux', 'Starbucks - Plaza de España', 'Plaza de España area, Centro', 40.4234, -3.7122),
  ('sbux', 'Starbucks - Atocha', 'Atocha area, Arganzuela', 40.4067, -3.6915),
  ('dunkin', 'Dunkin'' - Malasaña', 'Malasaña area, Centro', 40.426, -3.704),
  ('gines', 'Chocolatería San Ginés', 'Pasadizo de San Ginés, Centro', 40.4168, -3.7069),
  ('manolo', 'Manolo Bakes - Chamberí', 'Chamberí area', 40.434, -3.703),
  ('merc', 'Mercadona - Delicias', 'Delicias area, Arganzuela', 40.4, -3.6935),
  ('merc', 'Mercadona - Tetuán', 'Tetuán area', 40.459, -3.699),
  ('ahorra', 'Ahorramas - Retiro', 'Retiro area', 40.412, -3.675);

-- Branches of one chain share the same menu.
create temp table demo_item (chain text, name text, description text, price numeric, category text);
insert into demo_item values
  ('kfc', 'Chicken Bucket 8 pcs', 'Original recipe', 17.95, 'Buckets'),
  ('kfc', 'Chicken Strips 5 pcs', 'With one dip', 7.45, 'Chicken'),
  ('kfc', 'Hot Wings 6 pcs', 'Spicy', 5.95, 'Chicken'),
  ('kfc', 'Popcorn Chicken', 'Bite-size pieces', 4.95, 'Chicken'),
  ('kfc', 'Zinger Burger', 'Spicy crispy fillet', 6.45, 'Burgers'),
  ('kfc', 'Double Krunch', 'Two strips with sauce', 3.95, 'Burgers'),
  ('kfc', 'Twister Wrap', 'Strips in a tortilla wrap', 5.95, 'Burgers'),
  ('kfc', 'Fries', 'Regular', 2.65, 'Sides'),
  ('kfc', 'Corn on the Cob', 'With butter', 2.45, 'Sides'),
  ('kfc', 'Pepsi', '500 ml', 2.75, 'Drinks'),
  ('mcd', 'Big Mac', 'Two beef patties with Big Mac sauce', 5.40, 'Burgers'),
  ('mcd', 'CBO', 'Chicken, bacon and onion', 6.95, 'Burgers'),
  ('mcd', 'McPollo', 'Crispy chicken and lettuce', 5.40, 'Burgers'),
  ('mcd', 'Quarter Pounder with Cheese', 'Beef and melted cheese', 5.70, 'Burgers'),
  ('mcd', 'Cheeseburger', 'Beef, cheese and pickles', 2.20, 'Burgers'),
  ('mcd', 'Chicken McNuggets 9 pcs', 'With one dip', 5.90, 'Chicken'),
  ('mcd', 'Fries', 'Medium', 2.60, 'Sides'),
  ('mcd', 'Gazpacho', 'Chilled, seasonal', 2.60, 'Sides'),
  ('mcd', 'McFlurry Oreo', 'Soft serve with Oreo', 3.40, 'Desserts'),
  ('mcd', 'Coca-Cola', 'Medium', 2.60, 'Drinks'),
  ('goiko', 'Kevin Bacon', 'Beef with bacon and crispy onion', 15.70, 'Burgers'),
  ('goiko', 'Kevin Costner', 'Beef with BBQ and onion rings', 18.90, 'Burgers'),
  ('goiko', 'Pigma', 'Beef with melted cheese', 15.90, 'Burgers'),
  ('goiko', 'Chick Norris', 'Crispy chicken burger', 16.90, 'Burgers'),
  ('goiko', 'Don Vito', 'Double smash burger', 14.90, 'Burgers'),
  ('goiko', 'Teques', 'Venezuelan cheese sticks', 9.90, 'Starters'),
  ('goiko', 'Nachorreo', 'Nachos with cheese', 14.90, 'Starters'),
  ('goiko', 'Crispy Chicken Wings', 'With sauce', 11.90, 'Starters'),
  ('goiko', 'Frozen Goiko', 'Frozen dessert', 5.90, 'Desserts'),
  ('goiko', 'Coca-Cola', '500 ml', 2.90, 'Drinks'),
  ('tele', 'Barbacoa Pizza', 'Medium, beef and BBQ sauce', 14.95, 'Pizza'),
  ('tele', 'Carbonara Pizza', 'Medium, cream and bacon', 14.95, 'Pizza'),
  ('tele', 'Four Cheese Pizza', 'Medium', 14.45, 'Pizza'),
  ('tele', 'Margherita Pizza', 'Medium', 10.95, 'Pizza'),
  ('tele', 'Hawaiian Pizza', 'Medium, ham and pineapple', 13.95, 'Pizza'),
  ('tele', 'Chicken Wings 8 pcs', 'BBQ', 6.95, 'Sides'),
  ('tele', 'Garlic Bread', 'With cheese', 4.45, 'Sides'),
  ('tele', 'Potato Wedges', 'With one dip', 3.95, 'Sides'),
  ('tele', 'Chocolate Brownie', 'Warm', 3.95, 'Desserts'),
  ('tele', 'Pepsi', '500 ml', 2.45, 'Drinks'),
  ('cien', 'Spanish Omelette Montadito', 'Omelette and aioli', 2.00, 'Montaditos'),
  ('cien', 'Chicken & Cheese Montadito', 'Grilled chicken', 2.00, 'Montaditos'),
  ('cien', 'Tuna & Pepper Montadito', 'Tuna with piquillo pepper', 2.00, 'Montaditos'),
  ('cien', 'Manchego Montadito', 'Manchego and olive oil', 2.00, 'Montaditos'),
  ('cien', 'Calamari Montadito', 'Fried calamari and aioli', 2.50, 'Montaditos'),
  ('cien', 'Chocolate Montadito', 'Sweet roll with chocolate', 1.50, 'Desserts'),
  ('cien', 'Patatas Bravas', 'Spicy tomato sauce', 3.90, 'Sides'),
  ('cien', 'Nachos', 'With cheese and guacamole', 5.50, 'Sides'),
  ('cien', 'Olives', 'Small bowl', 1.90, 'Sides'),
  ('cien', 'Lemonade', 'Large', 2.50, 'Drinks'),
  ('rodilla', 'Ensaladilla Sandwich', 'Potato and vegetable salad', 1.95, 'Sandwiches'),
  ('rodilla', 'Tuna Sandwich', 'Tuna and tomato', 1.95, 'Sandwiches'),
  ('rodilla', 'Curry Chicken Sandwich', 'Creamy curry chicken', 1.95, 'Sandwiches'),
  ('rodilla', 'Cheese & Walnut Sandwich', 'Soft cheese', 1.95, 'Sandwiches'),
  ('rodilla', 'Salmon Sandwich', 'Smoked salmon', 2.45, 'Sandwiches'),
  ('rodilla', 'Pack of 12 Sandwiches', 'Assorted, serves 3', 21.45, 'Packs'),
  ('rodilla', 'Savoury Croissant', 'Toasted, with cheese', 4.60, 'Bakery'),
  ('rodilla', 'Caesar Salad', 'Chicken and parmesan', 7.95, 'Salads'),
  ('rodilla', 'Coffee with Milk', 'Regular', 1.95, 'Drinks'),
  ('rodilla', 'Orange Juice', 'Freshly squeezed', 3.20, 'Drinks'),
  ('sbux', 'Caffe Latte', 'Tall', 3.95, 'Hot drinks'),
  ('sbux', 'Cappuccino', 'Tall', 3.95, 'Hot drinks'),
  ('sbux', 'Caramel Macchiato', 'Tall, vanilla and caramel', 4.75, 'Hot drinks'),
  ('sbux', 'Caffe Americano', 'Tall', 2.95, 'Hot drinks'),
  ('sbux', 'Hot Chocolate', 'Tall', 4.25, 'Hot drinks'),
  ('sbux', 'Iced Latte', 'Tall', 4.25, 'Cold drinks'),
  ('sbux', 'Caramel Frappuccino', 'Tall, blended', 5.45, 'Cold drinks'),
  ('sbux', 'Java Chip Frappuccino', 'Tall, blended', 5.75, 'Cold drinks'),
  ('sbux', 'Butter Croissant', 'Baked daily', 2.45, 'Bakery'),
  ('sbux', 'Blueberry Muffin', 'Baked daily', 3.25, 'Bakery'),
  ('dunkin', 'Glazed Donut', 'Classic', 1.95, 'Donuts'),
  ('dunkin', 'Boston Kreme', 'Custard filling, chocolate top', 2.45, 'Donuts'),
  ('dunkin', 'Chocolate Frosted Donut', 'With sprinkles', 2.25, 'Donuts'),
  ('dunkin', 'Strawberry Frosted Donut', 'With sprinkles', 2.25, 'Donuts'),
  ('dunkin', 'Munchkins 10 pcs', 'Assorted donut bites', 4.95, 'Donuts'),
  ('dunkin', 'Box of 6 Donuts', 'Assorted', 10.95, 'Donuts'),
  ('dunkin', 'Original Coffee', 'Medium', 2.35, 'Drinks'),
  ('dunkin', 'Iced Latte', 'Medium', 3.65, 'Drinks'),
  ('dunkin', 'Hot Chocolate', 'Medium', 3.25, 'Drinks'),
  ('dunkin', 'Cheese Bagel', 'Toasted', 4.25, 'Breakfast'),
  ('gines', 'Chocolate with 6 Churros', 'The house classic', 5.80, 'Churros'),
  ('gines', 'Chocolate with 2 Porras', 'Thick fried dough sticks', 5.80, 'Churros'),
  ('gines', '6 Churros', 'Without chocolate', 2.90, 'Churros'),
  ('gines', '2 Porras', 'Without chocolate', 2.90, 'Churros'),
  ('gines', 'Cup of Chocolate', 'Thick hot chocolate', 3.50, 'Chocolate'),
  ('gines', 'Chocolate-Dipped Churros', '4 pieces', 4.50, 'Churros'),
  ('gines', 'Coffee with Milk', 'Regular', 2.40, 'Drinks'),
  ('gines', 'Espresso', 'Single', 1.90, 'Drinks'),
  ('gines', 'Orange Juice', 'Freshly squeezed', 4.00, 'Drinks'),
  ('gines', 'Ice Cream', 'Two scoops', 4.50, 'Desserts'),
  ('manolo', 'Box of 6 Manolitos', 'Original mini croissants', 5.50, 'Manolitos'),
  ('manolo', 'Box of 12 Manolitos', 'Original mini croissants', 9.95, 'Manolitos'),
  ('manolo', 'Chocolate Manolitos 6 pcs', 'Dark chocolate', 6.50, 'Manolitos'),
  ('manolo', 'White Chocolate Manolitos 6 pcs', 'White chocolate', 6.50, 'Manolitos'),
  ('manolo', 'Savoury Manolito', 'Turkey and cheese', 2.95, 'Savoury'),
  ('manolo', 'Avocado Toast', 'With tomato', 5.50, 'Savoury'),
  ('manolo', 'Palmier', 'Puff pastry', 2.50, 'Bakery'),
  ('manolo', 'Coffee with Milk', 'Regular', 1.95, 'Drinks'),
  ('manolo', 'Cappuccino', 'Regular', 2.60, 'Drinks'),
  ('manolo', 'Orange Juice', 'Freshly squeezed', 3.20, 'Drinks'),
  ('merc', 'Whole Milk 1L', 'Carton', 0.95, 'Dairy'),
  ('merc', 'Manchego Cheese 250g', 'Semi-cured', 4.35, 'Dairy'),
  ('merc', 'Eggs 12 pcs', 'Free range', 2.65, 'Dairy'),
  ('merc', 'Extra Virgin Olive Oil 1L', 'Spanish olive oil', 5.95, 'Pantry'),
  ('merc', 'Round Rice 1kg', 'For paella', 1.45, 'Pantry'),
  ('merc', 'Tinned Tuna 3 pcs', 'In olive oil', 2.95, 'Pantry'),
  ('merc', 'Spanish Omelette 600g', 'Potato and onion, ready to eat', 2.85, 'Ready to eat'),
  ('merc', 'Gazpacho 1L', 'Chilled', 2.35, 'Ready to eat'),
  ('merc', 'Tomatoes 1kg', 'Fresh produce', 2.15, 'Fruit & Vegetables'),
  ('merc', 'Mineral Water 1.5L', '6-pack', 2.25, 'Drinks'),
  ('ahorra', 'Whole Milk 1L', 'Carton', 1.00, 'Dairy'),
  ('ahorra', 'Manchego Cheese 250g', 'Semi-cured', 4.40, 'Dairy'),
  ('ahorra', 'Eggs 12 pcs', 'Free range', 2.70, 'Dairy'),
  ('ahorra', 'Extra Virgin Olive Oil 1L', 'Spanish olive oil', 6.00, 'Pantry'),
  ('ahorra', 'Round Rice 1kg', 'For paella', 1.50, 'Pantry'),
  ('ahorra', 'Tinned Tuna 3 pcs', 'In olive oil', 3.00, 'Pantry'),
  ('ahorra', 'Spanish Omelette 600g', 'Potato and onion, ready to eat', 2.90, 'Ready to eat'),
  ('ahorra', 'Gazpacho 1L', 'Chilled', 2.40, 'Ready to eat'),
  ('ahorra', 'Tomatoes 1kg', 'Fresh produce', 2.20, 'Fruit & Vegetables'),
  ('ahorra', 'Mineral Water 1.5L', '6-pack', 2.30, 'Drinks');

-- The id is derived from the name, so running the file again adds no duplicates.
insert into public.restaurants
  (id, name, description, cuisine, address, lat, lng, delivery_fee, min_order, eta_minutes, image_url)
select md5('demo:' || b.name)::uuid, b.name, c.description, c.cuisine, b.address, b.lat, b.lng,
       c.delivery_fee, c.min_order, c.eta_minutes, c.image_url
from demo_branch b join demo_chain c using (chain)
on conflict (id) do nothing;

insert into public.menu_items (restaurant_id, name, description, price, category)
select md5('demo:' || b.name)::uuid, i.name, i.description, i.price, i.category
from demo_branch b
join demo_item i using (chain)
where not exists (
  select 1 from public.menu_items m where m.restaurant_id = md5('demo:' || b.name)::uuid
);

drop table demo_chain, demo_branch, demo_item;
