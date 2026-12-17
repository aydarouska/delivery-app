// POST /functions/v1/stripe-webhook   (Stripe → payment_intent.* events)
//
// Deployed with --no-verify-jwt. Authenticity is checked with the
// Stripe-Signature header (HMAC-SHA256 of "timestamp.payload").
import { adminClient, hmacHex, json, requireEnv, safeEqual } from '../_shared/utils.ts';

const TOLERANCE_SECONDS = 300;

async function verifyStripeSignature(payload: string, header: string, secret: string) {
  const parts = Object.fromEntries(
    header.split(',').map((p) => p.split('=') as [string, string]),
  );
  const timestamp = Number(parts['t']);
  if (!timestamp || Math.abs(Date.now() / 1000 - timestamp) > TOLERANCE_SECONDS) return false;
  const expected = await hmacHex('SHA-256', secret, `${timestamp}.${payload}`);
  const signatures = header
    .split(',')
    .filter((p) => p.startsWith('v1='))
    .map((p) => p.slice(3));
  return signatures.some((sig) => safeEqual(expected, sig));
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  const payload = await req.text();
  const signature = req.headers.get('Stripe-Signature') ?? '';
  const valid = await verifyStripeSignature(payload, signature, requireEnv('STRIPE_WEBHOOK_SECRET'));
  if (!valid) return json({ error: 'Invalid signature' }, 400);

  const event = JSON.parse(payload);
  const intent = event.data?.object;
  const orderId: string | undefined = intent?.metadata?.order_id;

  let success: boolean | null = null;
  if (event.type === 'payment_intent.succeeded') success = true;
  if (event.type === 'payment_intent.payment_failed') success = false;
  if (success === null || !orderId) return json({ ignored: event.type });

  const { error } = await adminClient().rpc('confirm_payment', {
    p_order_id: orderId,
    p_provider: 'stripe',
    p_payment_ref: intent.id,
    p_success: success,
  });
  if (error) {
    console.error('confirm_payment failed', error);
    return json({ error: 'Could not update order' }, 500); // Stripe retries
  }
  return json({ received: true });
});
