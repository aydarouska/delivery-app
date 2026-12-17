// Run: deno test supabase/functions/tests/
// Checks our concatenation against the worked example in Paymob's docs.
import { assertEquals } from 'jsr:@std/assert@1';
import { paymobHmacString } from '../paymob-webhook/hmac.ts';

Deno.test('Paymob HMAC string matches the documented example', () => {
  const obj = {
    amount_cents: 100,
    created_at: '2020-03-25T18:39:44.719228',
    currency: 'EGP',
    error_occured: false,
    has_parent_transaction: false,
    id: 2556706,
    integration_id: 6741,
    is_3d_secure: true,
    is_auth: false,
    is_capture: false,
    is_refunded: false,
    is_standalone_payment: true,
    is_voided: false,
    order: { id: 4778239 },
    owner: 4705,
    pending: false,
    source_data: { pan: '2346', sub_type: 'MasterCard', type: 'card' },
    success: true,
  };
  assertEquals(
    paymobHmacString(obj),
    '1002020-03-25T18:39:44.719228EGPfalsefalse25567066741truefalsefalsefalsetruefalse47782394705false2346MasterCardcardtrue',
  );
});
