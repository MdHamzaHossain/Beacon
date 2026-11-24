// Beacon push relay - a free Cloudflare Worker.
//
//   Beacon app ──POST {to, title, body, data}──▶ this Worker ──FCM HTTP v1──▶ phone / browser
//              Authorization: Bearer <Firebase ID token>
//
// Why it exists: sending a push needs a secret service-account key.
// That key must never ship inside the app, and Cloud Functions isn't free,
// so it lives here, as a Cloudflare secret.
//
// Checks, in order:
//   1. The caller is a real signed-in Beacon user (ID token verified by Google)
//   2. The caller and the recipient share a chat (no spamming strangers)
//   3. Sends to every device token saved in pushTokens/{to}
//
// Config (see docs/PUSH.md):
//   vars:    FIREBASE_PROJECT_ID, FIREBASE_API_KEY      (wrangler.toml)
//   secret:  SERVICE_ACCOUNT_JSON                       (wrangler secret put)

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") return cors(new Response(null, { status: 204 }));
    if (request.method !== "POST") return reply({ error: "POST only" }, 405);

    try {
      // 1. Who is calling?
      const idToken = (request.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
      const sender = await verifyUser(idToken, env);
      if (!sender) return reply({ error: "Not signed in" }, 401);

      // Validate the body.
      const input = await request.json().catch(() => null);
      if (!input || typeof input.to !== "string" || typeof input.title !== "string") {
        return reply({ error: "Expected { to, title, body, data }" }, 400);
      }
      if (input.to === sender) return reply({ sent: 0 });

      const title = input.title.slice(0, 120);
      const body = String(input.body || "").slice(0, 400);
      const data = {};
      for (const [k, v] of Object.entries(input.data || {})) data[k] = String(v);

      const access = await googleAccessToken(env);

      // 2. Do they share a chat?
      const chatId = [sender, input.to].sort().join("_");
      const chat = await firestoreGet(env, access, `chats/${chatId}`);
      if (!chat) return reply({ error: "You don't share a chat with that user" }, 403);

      // 3. Send to each of the recipient's devices.
      const tokenDoc = await firestoreGet(env, access, `pushTokens/${input.to}`);
      const tokens = (tokenDoc?.fields?.tokens?.arrayValue?.values || [])
        .map((v) => v.stringValue)
        .filter(Boolean);

      let sent = 0;
      for (const token of tokens) {
        const ok = await sendFcm(env, access, token, title, body, data);
        if (ok) sent++;
      }

      return reply({ sent, devices: tokens.length });
    } catch (e) {
      console.error(e);
      return reply({ error: "Relay error" }, 500);
    }
  },
};

// ------------------------------------------------------------------ helpers

function cors(response) {
  response.headers.set("Access-Control-Allow-Origin", "*");
  response.headers.set("Access-Control-Allow-Headers", "Authorization, Content-Type");
  response.headers.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  return response;
}

function reply(json, status = 200) {
  return cors(
    new Response(JSON.stringify(json), {
      status,
      headers: { "Content-Type": "application/json" },
    }),
  );
}

/** Asks Google whether the ID token is valid. Returns the user's uid or null. */
async function verifyUser(idToken, env) {
  if (!idToken) return null;

  const res = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${env.FIREBASE_API_KEY}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ idToken }),
    },
  );
  if (!res.ok) return null;

  const json = await res.json();
  return json.users?.[0]?.localId || null;
}

async function firestoreGet(env, access, path) {
  const res = await fetch(
    `https://firestore.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents/${path}`,
    { headers: { Authorization: `Bearer ${access}` } },
  );
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`Firestore ${res.status}: ${await res.text()}`);
  return res.json();
}

async function sendFcm(env, access, token, title, body, data) {
  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${access}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title, body },
          data,
          android: {
            priority: "high",
            notification: { channel_id: "beacon_alerts" },
          },
        },
      }),
    },
  );

  if (!res.ok) console.warn("FCM rejected a token:", res.status, await res.text());
  return res.ok;
}

// Service-account → short-lived Google access token (cached ~55 min).
let cached = { token: null, expires: 0 };

async function googleAccessToken(env) {
  if (cached.token && Date.now() < cached.expires) return cached.token;

  const sa = JSON.parse(env.SERVICE_ACCOUNT_JSON);
  const now = Math.floor(Date.now() / 1000);

  const header = { alg: "RS256", typ: "JWT" };
  const claims = {
    iss: sa.client_email,
    scope: [
      "https://www.googleapis.com/auth/firebase.messaging",
      "https://www.googleapis.com/auth/datastore",
    ].join(" "),
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  };

  const unsigned = `${b64url(JSON.stringify(header))}.${b64url(JSON.stringify(claims))}`;

  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToBytes(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${b64urlBytes(new Uint8Array(signature))}`,
    }),
  });
  if (!res.ok) throw new Error(`Google token ${res.status}: ${await res.text()}`);

  const json = await res.json();
  cached = { token: json.access_token, expires: Date.now() + 55 * 60 * 1000 };
  return cached.token;
}

function b64url(text) {
  return b64urlBytes(new TextEncoder().encode(text));
}

function b64urlBytes(bytes) {
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToBytes(pem) {
  const base64 = pem.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}
