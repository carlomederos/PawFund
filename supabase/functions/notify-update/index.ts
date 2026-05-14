import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// Secrets — configure with: supabase secrets set KEY=value
const APNS_PRIVATE_KEY = Deno.env.get("APNS_PRIVATE_KEY")!;  // contenido del archivo .p8
const APNS_KEY_ID      = Deno.env.get("APNS_KEY_ID")!;        // Key ID de Apple Developer
const APPLE_TEAM_ID    = Deno.env.get("APPLE_TEAM_ID")!;      // Team ID de Apple Developer
const BUNDLE_ID        = Deno.env.get("APPLE_BUNDLE_ID")!;    // com.tuempresa.PawFund
const IS_PRODUCTION    = Deno.env.get("ENVIRONMENT") === "production";

serve(async (req) => {
  const { record } = await req.json(); // Database Webhook payload (INSERT en updates)

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );

  // 1. Obtener título de la campaña
  const { data: campaign } = await supabase
    .from("campaigns")
    .select("title")
    .eq("id", record.campaign_id)
    .single();

  // 2. Obtener donantes únicos de esa campaña
  const { data: donations } = await supabase
    .from("donations")
    .select("user_id")
    .eq("campaign_id", record.campaign_id);

  if (!donations?.length) return new Response("no donors", { status: 200 });

  const userIds = [...new Set(donations.map((d: any) => d.user_id))];

  // 3. Obtener device tokens
  const { data: users } = await supabase
    .from("users")
    .select("device_token")
    .in("id", userIds)
    .not("device_token", "is", null);

  if (!users?.length) return new Response("no tokens", { status: 200 });

  // 4. Generar JWT para APNs
  const jwt = await generateAPNsJWT();

  // 5. Enviar notificación a cada dispositivo
  const title = campaign?.title ?? "PawFund";
  const body  = `El albergue publicó una nueva actualización sobre "${title}"`;

  const results = await Promise.allSettled(
    users.map((u: any) => sendAPNs(u.device_token, { title, body }, jwt))
  );

  const sent = results.filter(r => r.status === "fulfilled").length;
  return new Response(`sent ${sent}/${users.length}`, { status: 200 });
});

// ─── APNs JWT ────────────────────────────────────────────────────────────────

async function generateAPNsJWT(): Promise<string> {
  const b64url = (str: string) =>
    btoa(str).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");

  const header  = b64url(JSON.stringify({ alg: "ES256", kid: APNS_KEY_ID }));
  const payload = b64url(JSON.stringify({ iss: APPLE_TEAM_ID, iat: Math.floor(Date.now() / 1000) }));

  const keyContent = APNS_PRIVATE_KEY
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\n/g, "");

  const binaryKey = Uint8Array.from(atob(keyContent), c => c.charCodeAt(0));

  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    binaryKey,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"]
  );

  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    cryptoKey,
    new TextEncoder().encode(`${header}.${payload}`)
  );

  const sig = btoa(String.fromCharCode(...new Uint8Array(signature)))
    .replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");

  return `${header}.${payload}.${sig}`;
}

async function sendAPNs(
  token: string,
  notification: { title: string; body: string },
  jwt: string
): Promise<void> {
  const host = IS_PRODUCTION
    ? "api.push.apple.com"
    : "api.sandbox.push.apple.com";

  await fetch(`https://${host}/3/device/${token}`, {
    method: "POST",
    headers: {
      authorization: `bearer ${jwt}`,
      "apns-topic": BUNDLE_ID,
      "apns-push-type": "alert",
      "content-type": "application/json",
    },
    body: JSON.stringify({
      aps: {
        alert: { title: notification.title, body: notification.body },
        sound: "default",
        badge: 1,
      },
    }),
  });
}
