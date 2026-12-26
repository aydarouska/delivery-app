#!/usr/bin/env node
/**
 * Creates the three demo accounts and links the restaurant owner to
 * the demo grill restaurant ("Beit El Mashweyat"). Safe to run more than once.
 *
 * Usage (from repo root):
 *   cd scripts && npm install
 *   SUPABASE_URL=https://xxx.supabase.co SUPABASE_SERVICE_ROLE_KEY=xxx npm run seed
 *
 * The service-role key is secret: use it only on your machine, never in an app.
 */
import { createClient } from '@supabase/supabase-js';

const url = process.env.SUPABASE_URL;
const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!url || !serviceKey) {
  console.error('Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY first.');
  process.exit(1);
}

const admin = createClient(url, serviceKey, {
  auth: { autoRefreshToken: false, persistSession: false },
});

const PASSWORD = 'Demo@12345';
const DEMO_RESTAURANT_ID = '11111111-1111-1111-1111-111111111111';

const users = [
  { email: 'customer@demo.app', role: 'customer', full_name: 'أحمد العميل', phone: '01000000001' },
  { email: 'driver@demo.app', role: 'driver', full_name: 'محمود المندوب', phone: '01000000002' },
  { email: 'restaurant@demo.app', role: 'restaurant', full_name: 'بيت المشويات', phone: '01000000003' },
];

async function findUserByEmail(email) {
  // listUsers is paginated; demo projects are small, so one big page is enough.
  const { data, error } = await admin.auth.admin.listUsers({ page: 1, perPage: 1000 });
  if (error) throw error;
  return data.users.find((u) => u.email === email);
}

async function ensureUser({ email, role, full_name, phone }) {
  const existing = await findUserByEmail(email);
  if (existing) {
    console.log(`✓ ${email} already exists`);
    return existing.id;
  }
  const { data, error } = await admin.auth.admin.createUser({
    email,
    password: PASSWORD,
    email_confirm: true,
    user_metadata: { role, full_name, phone },
  });
  if (error) throw error;
  console.log(`+ created ${email}`);
  return data.user.id;
}

const ids = {};
for (const user of users) {
  ids[user.role] = await ensureUser(user);
}

const { error: linkError } = await admin
  .from('restaurants')
  .update({ owner_id: ids.restaurant })
  .eq('id', DEMO_RESTAURANT_ID);
if (linkError) throw linkError;
console.log('✓ restaurant@demo.app now owns "بيت المشويات"');

console.log(`\nDemo accounts ready (password for all: ${PASSWORD})`);
for (const user of users) console.log(`  ${user.role.padEnd(10)} ${user.email}`);
