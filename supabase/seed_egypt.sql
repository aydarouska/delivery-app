-- =============================================================================
-- Alternative demo data: 15 popular places in Cairo with 10 items each.
-- Prices are in Egyptian pounds.
--
-- To switch the demo from Madrid to Cairo: remove the Madrid places, run this
-- file, assign the owner (scripts/seed_users.mjs), then rebuild the apps with
-- CURRENCY=EGP. Four more Cairo places in Arabic are in tests/test_data.sql.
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
  ('kfc', 'Fried chicken', 'Crispy fried chicken, sandwiches and family buckets', 25, 100, 35,
   'https://images.unsplash.com/photo-1626645738196-c2a7c87a8f58?w=500&q=60'),
  ('mcd', 'Burgers', 'Burgers, fries and desserts', 25, 100, 30,
   'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=500&q=60'),
  ('sbux', 'Cafe', 'Coffee, Frappuccino and fresh bakery', 20, 80, 25,
   'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=500&q=60'),
  ('dunkin', 'Cafe', 'Donuts, coffee and breakfast', 20, 60, 25,
   'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=500&q=60'),
  ('metro', 'Supermarket', 'Groceries, dairy and fresh produce', 30, 150, 45,
   'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&q=60'),
  ('kheir', 'Supermarket', 'Everyday groceries at good prices', 25, 150, 45,
   'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&q=60'),
  ('hyper', 'Supermarket', 'Hypermarket with everything for the home', 40, 200, 60,
   'https://images.unsplash.com/photo-1578916171728-46686eac8d58?w=500&q=60'),
  ('pizzahut', 'Pizza', 'Pan pizza, pasta and sides', 25, 120, 40,
   'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=500&q=60'),
  ('buffalo', 'Burgers', 'Grilled beef burgers and loaded fries', 25, 120, 35,
   'https://images.unsplash.com/photo-1550547660-d9450f859349?w=500&q=60'),
  ('tarek', 'Egyptian', 'Koshary, the classic Egyptian dish', 15, 50, 25,
   null);

create temp table demo_branch (chain text, name text, address text, lat float8, lng float8);
insert into demo_branch values
  ('kfc', 'KFC - Maadi', 'Road 9, Maadi', 29.9602, 31.2569),
  ('kfc', 'KFC - Nasr City', 'Abbas El Akkad St, Nasr City', 30.0609, 31.3372),
  ('kfc', 'KFC - Mohandessin', 'Gameat El Dowal St, Mohandessin', 30.051, 31.2009),
  ('sbux', 'Starbucks - Zamalek', '26th of July St, Zamalek', 30.0626, 31.2197),
  ('sbux', 'Starbucks - Heliopolis', 'Korba, Heliopolis', 30.0911, 31.3226),
  ('dunkin', 'Dunkin'' - Nasr City', 'Makram Ebeid St, Nasr City', 30.0626, 31.3456),
  ('dunkin', 'Dunkin'' - Dokki', 'Tahrir St, Dokki', 30.0384, 31.2122),
  ('mcd', 'McDonald''s - Downtown', 'Talaat Harb St, Downtown', 30.0478, 31.2386),
  ('pizzahut', 'Pizza Hut - Heliopolis', 'El Merghany St, Heliopolis', 30.088, 31.33),
  ('buffalo', 'Buffalo Burger - New Cairo', '90th St, New Cairo', 30.0286, 31.46),
  ('tarek', 'Koshary Abou Tarek', 'Champollion St, Downtown', 30.0502, 31.2377),
  ('metro', 'Metro Market - Zamalek', 'Ismail Mohamed St, Zamalek', 30.06, 31.223),
  ('metro', 'Metro Market - Maadi', 'Road 233, Degla, Maadi', 29.959, 31.272),
  ('kheir', 'Kheir Zaman - Nasr City', 'Mostafa El Nahas St, Nasr City', 30.056, 31.345),
  ('hyper', 'Hyper One - Sheikh Zayed', '26th of July Corridor, Sheikh Zayed', 30.03, 31.02);

-- Branches of one chain share the same menu. The three supermarkets share one too.
create temp table demo_item (chain text, name text, description text, price numeric, category text);
insert into demo_item values
  ('kfc', 'Mighty Zinger', 'Two spicy fillets with cheese', 215, 'Sandwiches'),
  ('kfc', 'Zinger Sandwich', 'Spicy crispy fillet', 165, 'Sandwiches'),
  ('kfc', 'Twister', 'Chicken strips in a tortilla wrap', 150, 'Sandwiches'),
  ('kfc', 'Rizo', 'Rice with chicken and sauce', 110, 'Meals'),
  ('kfc', 'Dinner Box', '3 chicken pieces, fries, coleslaw and bun', 240, 'Meals'),
  ('kfc', 'Bucket 9 pcs', 'Original or spicy', 520, 'Buckets'),
  ('kfc', 'Chicken Strips 5 pcs', 'With one dip', 185, 'Meals'),
  ('kfc', 'Fries', 'Regular', 45, 'Sides'),
  ('kfc', 'Coleslaw', 'Small cup', 35, 'Sides'),
  ('kfc', 'Pepsi', 'Can 330 ml', 25, 'Drinks'),
  ('mcd', 'Big Mac', 'Two beef patties with Big Mac sauce', 165, 'Burgers'),
  ('mcd', 'Big Tasty', 'Large beef patty with smoky sauce', 210, 'Burgers'),
  ('mcd', 'McChicken', 'Crispy chicken and mayo', 130, 'Burgers'),
  ('mcd', 'Chicken MACDO', 'Chicken patty with lettuce and mayo', 85, 'Burgers'),
  ('mcd', 'Cheeseburger', 'Beef, cheese and pickles', 80, 'Burgers'),
  ('mcd', 'Filet-O-Fish', 'Fish fillet with tartar sauce', 140, 'Burgers'),
  ('mcd', 'Chicken McNuggets 9 pcs', 'With one dip', 150, 'Chicken'),
  ('mcd', 'French Fries', 'Medium', 55, 'Sides'),
  ('mcd', 'McFlurry Oreo', 'Soft serve with Oreo', 75, 'Desserts'),
  ('mcd', 'Coca-Cola', 'Medium', 35, 'Drinks'),
  ('sbux', 'Caffe Latte', 'Tall, espresso and steamed milk', 115, 'Hot drinks'),
  ('sbux', 'Cappuccino', 'Tall', 110, 'Hot drinks'),
  ('sbux', 'Caramel Macchiato', 'Tall, vanilla and caramel', 135, 'Hot drinks'),
  ('sbux', 'Caffe Americano', 'Tall', 90, 'Hot drinks'),
  ('sbux', 'Signature Hot Chocolate', 'Tall', 125, 'Hot drinks'),
  ('sbux', 'Iced Latte', 'Tall', 120, 'Cold drinks'),
  ('sbux', 'Caramel Frappuccino', 'Tall, blended', 155, 'Cold drinks'),
  ('sbux', 'Java Chip Frappuccino', 'Tall, blended', 165, 'Cold drinks'),
  ('sbux', 'Butter Croissant', 'Baked daily', 75, 'Bakery'),
  ('sbux', 'Blueberry Muffin', 'Baked daily', 90, 'Bakery'),
  ('dunkin', 'Glazed Donut', 'Classic', 40, 'Donuts'),
  ('dunkin', 'Boston Kreme', 'Custard filling, chocolate top', 50, 'Donuts'),
  ('dunkin', 'Chocolate Frosted Donut', 'With sprinkles', 45, 'Donuts'),
  ('dunkin', 'Strawberry Frosted Donut', 'With sprinkles', 45, 'Donuts'),
  ('dunkin', 'Munchkins 10 pcs', 'Assorted donut bites', 110, 'Donuts'),
  ('dunkin', 'Box of 6 Donuts', 'Assorted', 230, 'Donuts'),
  ('dunkin', 'Original Coffee', 'Medium', 65, 'Drinks'),
  ('dunkin', 'Iced Latte', 'Medium', 95, 'Drinks'),
  ('dunkin', 'Hot Chocolate', 'Medium', 85, 'Drinks'),
  ('dunkin', 'Turkey & Cheese Bagel', 'Toasted', 120, 'Breakfast'),
  ('pizzahut', 'Margherita', 'Medium pan pizza', 185, 'Pizza'),
  ('pizzahut', 'Pepperoni', 'Medium pan pizza', 235, 'Pizza'),
  ('pizzahut', 'Super Supreme', 'Medium, beef and vegetables', 265, 'Pizza'),
  ('pizzahut', 'Chicken Supreme', 'Medium, chicken and peppers', 255, 'Pizza'),
  ('pizzahut', 'Veggie Lovers', 'Medium pan pizza', 210, 'Pizza'),
  ('pizzahut', 'Chicken Alfredo Pasta', 'Creamy baked pasta', 165, 'Pasta'),
  ('pizzahut', 'Garlic Bread', '4 pieces', 65, 'Sides'),
  ('pizzahut', 'Chicken Wings 6 pcs', 'BBQ or spicy', 145, 'Sides'),
  ('pizzahut', 'Chocolate Lava Cake', 'Warm', 95, 'Desserts'),
  ('pizzahut', 'Pepsi', '1 litre', 40, 'Drinks'),
  ('buffalo', 'Classic Burger 150g', 'Beef, cheese and house sauce', 160, 'Burgers'),
  ('buffalo', 'Double Burger 300g', 'Two beef patties', 245, 'Burgers'),
  ('buffalo', 'Bacon Mushroom Burger', 'Beef bacon and mushrooms', 210, 'Burgers'),
  ('buffalo', 'Jalapeno Burger', 'Spicy beef burger', 180, 'Burgers'),
  ('buffalo', 'Crispy Chicken Burger', 'Fried chicken breast', 165, 'Burgers'),
  ('buffalo', 'Cheese Fries', 'With cheddar sauce', 85, 'Sides'),
  ('buffalo', 'Onion Rings', '6 pieces', 70, 'Sides'),
  ('buffalo', 'Mozzarella Sticks', '5 pieces', 95, 'Sides'),
  ('buffalo', 'Coleslaw', 'Small cup', 35, 'Sides'),
  ('buffalo', 'Soft Drink', 'Can 330 ml', 25, 'Drinks'),
  ('tarek', 'Koshary Small', 'Rice, pasta, lentils and tomato sauce', 45, 'Koshary'),
  ('tarek', 'Koshary Medium', 'Rice, pasta, lentils and tomato sauce', 60, 'Koshary'),
  ('tarek', 'Koshary Large', 'Rice, pasta, lentils and tomato sauce', 75, 'Koshary'),
  ('tarek', 'Koshary Special', 'Extra crispy onions and chickpeas', 90, 'Koshary'),
  ('tarek', 'Crispy Onions', 'Extra portion', 15, 'Extras'),
  ('tarek', 'Chickpeas', 'Extra portion', 15, 'Extras'),
  ('tarek', 'Garlic Vinegar Sauce', 'Dakka', 8, 'Extras'),
  ('tarek', 'Rice Pudding', 'With nuts', 40, 'Desserts'),
  ('tarek', 'Creme Caramel', 'Chilled', 40, 'Desserts'),
  ('tarek', 'Mineral Water', '600 ml', 10, 'Drinks'),
  ('grocery', 'Fresh Milk 1L', 'Full cream', 48, 'Dairy'),
  ('grocery', 'White Cheese 500g', 'Feta style', 75, 'Dairy'),
  ('grocery', 'Eggs 30 pcs', 'Fresh tray', 165, 'Dairy'),
  ('grocery', 'Rice 1kg', 'Egyptian rice', 38, 'Pantry'),
  ('grocery', 'Pasta 400g', 'Penne', 18, 'Pantry'),
  ('grocery', 'Sunflower Oil 1L', 'Cooking oil', 95, 'Pantry'),
  ('grocery', 'Sugar 1kg', 'White sugar', 36, 'Pantry'),
  ('grocery', 'Tomatoes 1kg', 'Fresh produce', 20, 'Fruit & Vegetables'),
  ('grocery', 'Bananas 1kg', 'Fresh produce', 35, 'Fruit & Vegetables'),
  ('grocery', 'Mineral Water 1.5L', '6-pack', 60, 'Drinks');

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
join demo_item i
  on i.chain = case when b.chain in ('metro', 'kheir', 'hyper') then 'grocery' else b.chain end
where not exists (
  select 1 from public.menu_items m where m.restaurant_id = md5('demo:' || b.name)::uuid
);

drop table demo_chain, demo_branch, demo_item;
