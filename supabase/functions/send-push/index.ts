// POST /functions/v1/send-push   (called by the orders_notify DB trigger)
//
// Deployed with --no-verify-jwt; protected by the shared x-webhook-secret.
// Decides who should hear about the change and sends FCM HTTP v1 messages.
import { adminClient, json, requireEnv, safeEqual } from '../_shared/utils.ts';
import { getAccessToken, type ServiceAccount } from './fcm_auth.ts';

interface Payload {
  order_id: string;
  status: string;
  old_status: string | null;
  driver_assigned: boolean;
}

interface Message {
  userIds: string[];
  title: string;
  body: string;
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);
  if (!safeEqual(req.headers.get('x-webhook-secret') ?? '', requireEnv('PUSH_WEBHOOK_SECRET'))) {
    return json({ error: 'Unauthorized' }, 401);
  }

  const raw = Deno.env.get('FIREBASE_SERVICE_ACCOUNT');
  if (!raw) return json({ skipped: 'FIREBASE_SERVICE_ACCOUNT not set' });
  const serviceAccount: ServiceAccount = JSON.parse(raw);

  const payload: Payload = await req.json();
  const db = adminClient();
  const { data: order } = await db
    .from('orders')
    .select('id, customer_id, driver_id, total, restaurant:restaurants(name, owner_id)')
    .eq('id', payload.order_id)
    .single();
  if (!order) return json({ error: 'Order not found' }, 404);

  const messages = await buildMessages(payload, order);
  if (messages.length === 0) return json({ sent: 0 });

  const accessToken = await getAccessToken(serviceAccount);
  let sent = 0;
  for (const message of messages) {
    const { data: tokens } = await db
      .from('push_tokens')
      .select('token')
      .in('user_id', message.userIds);
    for (const { token } of tokens ?? []) {
      const ok = await sendFcm(serviceAccount.project_id, accessToken, token, message, order.id);
      if (ok === 'invalid') await db.from('push_tokens').delete().eq('token', token);
      if (ok === true) sent++;
    }
  }
  return json({ sent });
});

// deno-lint-ignore no-explicit-any
async function buildMessages(p: Payload, order: any): Promise<Message[]> {
  const shortId = `#${order.id.slice(0, 6).toUpperCase()}`;
  const restaurantName: string = order.restaurant?.name ?? 'المطعم';
  const owner: string | null = order.restaurant?.owner_id ?? null;
  const customer = [order.customer_id];
  const out: Message[] = [];

  if (p.driver_assigned) {
    out.push({ userIds: customer, title: 'المندوب اتعيّن 🛵', body: `في مندوب قبل توصيل طلبك ${shortId}` });
  }

  if (p.status === p.old_status) return out;

  switch (p.status) {
    case 'placed':
      if (owner) out.push({ userIds: [owner], title: 'طلب جديد 🔔', body: `وصلك طلب جديد ${shortId}` });
      break;
    case 'accepted': {
      out.push({ userIds: customer, title: 'طلبك اتقبل ✅', body: `${restaurantName} قبل طلبك وهيبدأ يحضّره` });
      // Let drivers know there is a delivery to grab.
      const { data: drivers } = await adminClient().from('profiles').select('id').eq('role', 'driver').limit(500);
      const ids = (drivers ?? []).map((d) => d.id);
      if (ids.length) out.push({ userIds: ids, title: 'توصيلة جديدة متاحة', body: `من ${restaurantName}` });
      break;
    }
    case 'preparing':
      out.push({ userIds: customer, title: 'أكلك بيتحضّر 👨‍🍳', body: `${restaurantName} بدأ يحضّر طلبك` });
      break;
    case 'ready':
      out.push({ userIds: customer, title: 'طلبك جاهز', body: 'المندوب في الطريق للمطعم ياخده' });
      if (order.driver_id) {
        out.push({ userIds: [order.driver_id], title: 'الطلب جاهز للاستلام', body: `استلم ${shortId} من ${restaurantName}` });
      }
      break;
    case 'picked_up':
      out.push({ userIds: customer, title: 'المندوب في الطريق ليك 🛵', body: 'تقدر تتابعه على الخريطة لايف' });
      break;
    case 'delivered':
      out.push({ userIds: customer, title: 'وصل! بالهنا والشفا ❤️', body: `طلبك ${shortId} اتسلّم` });
      break;
    case 'cancelled':
      out.push({ userIds: customer, title: 'الطلب اتلغى', body: `طلبك ${shortId} اتلغى` });
      if (order.driver_id) out.push({ userIds: [order.driver_id], title: 'التوصيلة اتلغت', body: shortId });
      break;
  }
  return out;
}

async function sendFcm(
  projectId: string,
  accessToken: string,
  token: string,
  message: Message,
  orderId: string,
): Promise<boolean | 'invalid'> {
  const res = await fetch(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${accessToken}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      message: {
        token,
        notification: { title: message.title, body: message.body },
        data: { order_id: orderId },
        android: { priority: 'high', notification: { sound: 'default' } },
        apns: { payload: { aps: { sound: 'default' } } },
      },
    }),
  });
  if (res.ok) return true;
  const text = await res.text();
  // Token expired / app uninstalled → remove it.
  if (res.status === 404 || text.includes('UNREGISTERED') || text.includes('INVALID_ARGUMENT')) {
    return 'invalid';
  }
  console.error('FCM error', res.status, text);
  return false;
}
