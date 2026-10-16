import crypto from "crypto";
import { config } from "../../config/env.js";

// SafePay Express Checkout: the server opens a payment session (a
// "tracker") and a short-lived client token, then sends the shopper to
// SafePay's hosted page. Whether they paid is always read back from
// SafePay's reporter API on this server — never taken from the redirect or
// a webhook body on its own.

const REQUEST_TIMEOUT_MS = 15_000;
export const PAID_STATE = "TRACKER_ENDED";

export const safepayEnabled = () => Boolean(config.safepay.publicKey && config.safepay.secretKey);

// SafePay takes amounts in the lowest denomination (paisa).
export const toPaisa = (amount) => Math.round(Number(amount) * 100);

async function request(method, path, body) {
  const response = await fetch(`${config.safepay.apiHost}${path}`, {
    method,
    headers: {
      Accept: "application/json",
      "Content-Type": "application/json",
      "X-SFPY-MERCHANT-SECRET": config.safepay.secretKey,
    },
    body: body ? JSON.stringify(body) : undefined,
    signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
  });
  const json = await response.json().catch(() => null);
  if (!response.ok) {
    const reason = json?.status?.errors?.join?.(", ") || json?.message || `HTTP ${response.status}`;
    throw new Error(`SafePay ${method} ${path} failed: ${reason}`);
  }
  return json;
}

export async function createSession({ amount, orderId }) {
  const json = await request("POST", "/order/payments/v3/", {
    merchant_api_key: config.safepay.publicKey,
    intent: "CYBERSOURCE",
    mode: "payment",
    currency: "PKR",
    amount: toPaisa(amount),
    metadata: { order_id: String(orderId) },
  });
  const tracker = json?.data?.tracker?.token;
  if (!tracker) throw new Error("SafePay session response had no tracker");
  return tracker;
}

// Client token the hosted page needs; valid for an hour.
export async function createTbt() {
  const json = await request("POST", "/client/passport/v1/token");
  const tbt = typeof json?.data === "string" ? json.data : json?.data?.token;
  if (!tbt) throw new Error("SafePay passport response had no token");
  return tbt;
}

// Same URL shape @sfpy/node-core's createCheckoutUrl builds.
export function checkoutUrl({ tracker, tbt, redirectUrl, cancelUrl }) {
  const params = new URLSearchParams({
    environment: config.safepay.env,
    tracker,
    tbt,
    source: "hosted",
    redirect_url: redirectUrl,
    cancel_url: cancelUrl,
  });
  return `${config.safepay.checkoutHost}?${params}`;
}

// The tracker's current state and amount, straight from SafePay.
export async function fetchTracker(tracker) {
  const json = await request("GET", `/reporter/api/v1/payments/${encodeURIComponent(tracker)}`);
  const data = json?.data || {};
  const t = data.tracker || data;
  const totals = t.purchase_totals?.quote_amount || t.purchase_totals?.base_amount || {};
  const amount = totals.amount ?? t.amount ?? data.amount;
  const currency = totals.currency ?? t.currency ?? data.currency;
  const result = {
    token: t.token || tracker,
    state: t.state || data.state || null,
    amount: amount === undefined || amount === null ? null : Number(amount),
    currency: currency || null,
  };
  if (result.state === PAID_STATE && result.amount === null) {
    console.warn("[safepay] reporter response had no amount; raw:", JSON.stringify(json).slice(0, 2000));
  }
  return result;
}

// Webhooks are signed with the endpoint's shared secret: HMAC-SHA512, hex.
// SafePay's docs sign "the payload as JSON" without pinning down whether
// that is the raw body, the re-serialised event or its `data`, so each is
// accepted. Nothing is settled from the webhook body anyway — a valid
// signature only earns a lookup against the reporter API.
export function verifyWebhookSignature(rawBody, signature) {
  const secret = config.safepay.webhookSecret;
  if (!secret || !signature || !rawBody) return false;
  const given = Buffer.from(String(signature).trim().toLowerCase());
  const candidates = [rawBody];
  try {
    const parsed = JSON.parse(rawBody.toString("utf8"));
    candidates.push(Buffer.from(JSON.stringify(parsed)));
    if (parsed?.data) candidates.push(Buffer.from(JSON.stringify(parsed.data)));
  } catch {
    return false;
  }
  return candidates.some((body) => {
    const expected = Buffer.from(crypto.createHmac("sha512", secret).update(body).digest("hex"));
    return expected.length === given.length && crypto.timingSafeEqual(expected, given);
  });
}
