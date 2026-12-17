// POST /functions/v1/create-payment   body: { order_id }
//
// Starts an online payment for an order that belongs to the caller.
// The amount always comes from the database (never from the app).
//   stripe → returns { client_secret } for the Flutter Payment Sheet
//   paymob → returns { checkout_url } for Paymob Unified Checkout
//
// The order is marked paid only by the provider's webhook.
import { adminClient, corsHeaders, getUser, json, requireEnv, toMinorUnits } from '../_shared/utils.ts';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  try {
    const user = await getUser(req);
    if (!user) return json({ error: 'Unauthorized' }, 401);

    const { order_id } = await req.json();
    if (typeof order_id !== 'string') return json({ error: 'order_id is required' }, 400);

    const db = adminClient();
    const { data: order, error } = await db
      .from('orders')
      .select('id, customer_id, status, total, payment_method, payment_status, delivery_address, order_items(name, unit_price, quantity), customer:profiles!orders_customer_id_fkey(full_name, phone)')
      .eq('id', order_id)
      .single();

    if (error || !order) return json({ error: 'Order not found' }, 404);
    if (order.customer_id !== user.id) return json({ error: 'Forbidden' }, 403);
    if (order.status !== 'pending_payment' || order.payment_status === 'paid') {
      return json({ error: 'Order is not awaiting payment' }, 409);
    }

    const amount = toMinorUnits(order.total);
    const currency = (Deno.env.get('CURRENCY') ?? 'EGP').toUpperCase();

    if (order.payment_method === 'stripe') {
      const intent = await createStripeIntent(order.id, amount, currency);
      await db.rpc('set_payment_ref', { p_order_id: order.id, p_payment_ref: intent.id });
      return json({ provider: 'stripe', client_secret: intent.client_secret });
    }

    if (order.payment_method === 'paymob') {
      // deno-lint-ignore no-explicit-any
      const customer = (order as any).customer ?? {};
      const intention = await createPaymobIntention({
        orderId: order.id,
        amount,
        currency,
        customerName: customer.full_name ?? 'Customer',
        phone: customer.phone ?? '+201000000000',
        email: user.email ?? 'customer@example.com',
        address: order.delivery_address,
        // deno-lint-ignore no-explicit-any
        items: (order.order_items as any[]).map((i) => ({
          name: i.name,
          amount: toMinorUnits(i.unit_price),
          quantity: i.quantity,
        })),
      });
      await db.rpc('set_payment_ref', { p_order_id: order.id, p_payment_ref: String(intention.id) });
      const base = Deno.env.get('PAYMOB_BASE_URL') ?? 'https://accept.paymob.com';
      const publicKey = requireEnv('PAYMOB_PUBLIC_KEY');
      const checkoutUrl =
        `${base}/unifiedcheckout/?publicKey=${encodeURIComponent(publicKey)}` +
        `&clientSecret=${encodeURIComponent(intention.client_secret)}`;
      return json({ provider: 'paymob', checkout_url: checkoutUrl });
    }

    return json({ error: 'Cash orders do not need online payment' }, 400);
  } catch (e) {
    console.error('create-payment failed', e);
    return json({ error: (e as Error).message }, 500);
  }
});

// ---------- Stripe ----------

async function createStripeIntent(orderId: string, amount: number, currency: string) {
  const body = new URLSearchParams({
    amount: String(amount),
    currency: currency.toLowerCase(),
    'automatic_payment_methods[enabled]': 'true',
    'metadata[order_id]': orderId,
    description: `Order ${orderId}`,
  });
  const res = await fetch('https://api.stripe.com/v1/payment_intents', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${requireEnv('STRIPE_SECRET_KEY')}`,
      'Content-Type': 'application/x-www-form-urlencoded',
      // Same order → same PaymentIntent if the customer taps "pay" again.
      'Idempotency-Key': `order-${orderId}-${amount}`,
    },
    body,
  });
  const data = await res.json();
  if (!res.ok) throw new Error(`Stripe: ${data?.error?.message ?? res.status}`);
  return data as { id: string; client_secret: string };
}

// ---------- Paymob (Intention API) ----------

interface PaymobInput {
  orderId: string;
  amount: number;
  currency: string;
  customerName: string;
  phone: string;
  email: string;
  address: string;
  items: { name: string; amount: number; quantity: number }[];
}

async function createPaymobIntention(input: PaymobInput) {
  const base = Deno.env.get('PAYMOB_BASE_URL') ?? 'https://accept.paymob.com';
  const integrationIds = requireEnv('PAYMOB_INTEGRATION_IDS')
    .split(',')
    .map((id) => Number(id.trim()))
    .filter(Boolean);
  const [firstName, ...rest] = input.customerName.trim().split(/\s+/);

  // Items must add up to `amount`; the delivery fee is added as its own line.
  const itemsTotal = input.items.reduce((s, i) => s + i.amount * i.quantity, 0);
  const items = [...input.items];
  if (input.amount > itemsTotal) {
    items.push({ name: 'Delivery fee', amount: input.amount - itemsTotal, quantity: 1 });
  }

  const res = await fetch(`${base}/v1/intention/`, {
    method: 'POST',
    headers: {
      Authorization: `Token ${requireEnv('PAYMOB_SECRET_KEY')}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      amount: input.amount,
      currency: input.currency,
      payment_methods: integrationIds,
      items,
      billing_data: {
        first_name: firstName || 'Customer',
        last_name: rest.join(' ') || 'NA',
        phone_number: input.phone,
        email: input.email,
        street: input.address || 'NA',
        building: 'NA',
        floor: 'NA',
        apartment: 'NA',
        city: 'Cairo',
        state: 'Cairo',
        country: 'EGY',
      },
      // Unique per attempt; the webhook reads the order id before the "_".
      special_reference: `${input.orderId}_${Date.now()}`,
      extras: { order_id: input.orderId },
      notification_url: `${requireEnv('SUPABASE_URL')}/functions/v1/paymob-webhook`,
      ...(Deno.env.get('PAYMOB_REDIRECT_URL')
        ? { redirection_url: Deno.env.get('PAYMOB_REDIRECT_URL') }
        : {}),
    }),
  });
  const data = await res.json();
  if (!res.ok) throw new Error(`Paymob: ${JSON.stringify(data)}`);
  return data as { id: string | number; client_secret: string };
}
