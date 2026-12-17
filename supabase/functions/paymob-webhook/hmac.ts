// Paymob "Transaction Processed" HMAC: these 20 fields, in this exact order,
// concatenated with no separator, then HMAC-SHA512 with the HMAC secret.
// https://developers.paymob.com/paymob-docs/developers/webhook-callbacks-and-hmac/hmac
const FIELDS = [
  'amount_cents',
  'created_at',
  'currency',
  'error_occured',
  'has_parent_transaction',
  'id',
  'integration_id',
  'is_3d_secure',
  'is_auth',
  'is_capture',
  'is_refunded',
  'is_standalone_payment',
  'is_voided',
  'order.id',
  'owner',
  'pending',
  'source_data.pan',
  'source_data.sub_type',
  'source_data.type',
  'success',
] as const;

// deno-lint-ignore no-explicit-any
function pick(obj: any, path: string): unknown {
  return path.split('.').reduce((value, key) => (value == null ? undefined : value[key]), obj);
}

/**
 * Builds the string Paymob signs. Values are used exactly as received.
 * Paymob doesn't document how `null` is stringified; we use "" — if a wallet
 * callback ever fails verification, compare with the Integration Wizard's
 * HMAC Signature Troubleshooter (https://wizard.paymob.com/).
 */
// deno-lint-ignore no-explicit-any
export function paymobHmacString(obj: any): string {
  return FIELDS.map((field) => {
    const value = pick(obj, field);
    return value === null || value === undefined ? '' : String(value);
  }).join('');
}
