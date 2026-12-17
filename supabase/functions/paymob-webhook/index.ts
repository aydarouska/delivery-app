// POST /functions/v1/paymob-webhook?hmac=...   (Paymob "Transaction Processed" callback)
//
// Deployed with --no-verify-jwt: Paymob doesn't send a Supabase JWT.
// Authenticity is proven with HMAC-SHA512 over 20 fields in Paymob's order.
import { adminClient, hmacHex, json, requireEnv, safeEqual, toMinorUnits } from '../_shared/utils.ts';
import { paymobHmacString } from './hmac.ts';

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  const received = new URL(req.url).searchParams.get('hmac') ?? '';
  // deno-lint-ignore no-explicit-any
  let body: any;
  try {
    body = await req.json();
  } catch {
    return json({ error: 'Invalid JSON' }, 400);
  }

  const obj = body?.obj;
  if (body?.type !== 'TRANSACTION' || !obj) {
    return json({ ignored: true }); // other callback types (e.g. TOKEN)
  }

  const expected = await hmacHex('SHA-512', requireEnv('PAYMOB_HMAC_SECRET'), paymobHmacString(obj));
  if (!safeEqual(expected, received.toLowerCase())) {
    console.warn('Paymob HMAC mismatch for transaction', obj.id);
    return json({ error: 'Invalid HMAC' }, 401);
  }

  // Still processing (e.g. kiosk cash not paid yet): wait for the next callback.
  if (obj.pending === true) return json({ pending: true });

  const reference: string =
    obj.order?.merchant_order_id ?? obj.merchant_order_id ?? obj.payment_key_claims?.extra?.order_id ?? '';
  const orderId = reference.split('_')[0];
  if (!orderId) return json({ error: 'Missing order reference' }, 400);

  const db = adminClient();
  const { data: order } = await db.from('orders').select('total').eq('id', orderId).single();
  if (!order) return json({ error: 'Order not found' }, 404);

  // Defence in depth: the paid amount must match the order total.
  const success = obj.success === true && Number(obj.amount_cents) === toMinorUnits(order.total);

  const { error } = await db.rpc('confirm_payment', {
    p_order_id: orderId,
    p_provider: 'paymob',
    p_payment_ref: String(obj.id),
    p_success: success,
  });
  if (error) {
    console.error('confirm_payment failed', error);
    return json({ error: 'Could not update order' }, 500); // Paymob will retry
  }
  return json({ received: true, success });
});
