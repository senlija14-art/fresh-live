// Supabase Edge Function: supabase/functions/zego-room-token/index.ts
// ZEGO Token04 generator. Keep ZEGO_SERVER_SECRET in Supabase Secrets only.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function concatBytes(...arrays: Uint8Array[]): Uint8Array {
  const length = arrays.reduce((sum, a) => sum + a.length, 0);
  const result = new Uint8Array(length);
  let offset = 0;
  for (const a of arrays) {
    result.set(a, offset);
    offset += a.length;
  }
  return result;
}

function uint16(value: number): Uint8Array {
  const out = new Uint8Array(2);
  new DataView(out.buffer).setUint16(0, value, false);
  return out;
}

function uint64(value: number): Uint8Array {
  const out = new Uint8Array(8);
  new DataView(out.buffer).setBigUint64(0, BigInt(value), false);
  return out;
}

function base64(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary);
}

async function generateToken04(
  appId: number,
  userId: string,
  serverSecret: string,
  expireSeconds: number,
): Promise<string> {
  const secretBytes = new TextEncoder().encode(serverSecret);
  if (secretBytes.length !== 32) {
    throw new Error("ZEGO_SERVER_SECRET must be exactly 32 bytes.");
  }

  const now = Math.floor(Date.now() / 1000);
  const expireAt = now + expireSeconds;
  const nonce = crypto.getRandomValues(new Uint32Array(1))[0];

  const tokenPayload = {
    app_id: appId,
    user_id: userId,
    nonce,
    ctime: now,
    expire: expireAt,
    payload: "",
  };

  const iv = crypto.getRandomValues(new Uint8Array(16));
  const key = await crypto.subtle.importKey(
    "raw",
    secretBytes,
    { name: "AES-CBC" },
    false,
    ["encrypt"],
  );

  const plain = new TextEncoder().encode(JSON.stringify(tokenPayload));
  // WebCrypto AES-CBC applies PKCS#7 padding as required by ZEGO Token04.
  const encryptedBuffer = await crypto.subtle.encrypt(
    { name: "AES-CBC", iv },
    key,
    plain,
  );
  const encrypted = new Uint8Array(encryptedBuffer);

  const packed = concatBytes(
    uint64(expireAt),
    uint16(iv.length),
    iv,
    uint16(encrypted.length),
    encrypted,
  );

  return "04" + base64(packed);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const appId = Number(Deno.env.get("ZEGO_APP_ID") ?? "169319773");
    const serverSecret = Deno.env.get("ZEGO_SERVER_SECRET") ?? "";
    if (!Number.isSafeInteger(appId) || appId <= 0 || !serverSecret) {
      return json({ error: "ZEGO secrets are not configured." }, 500);
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader?.startsWith("Bearer ")) {
      return json({ error: "Sign-in required." }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const authResponse = await fetch(`${supabaseUrl}/auth/v1/user`, {
      headers: {
        apikey: supabaseAnonKey,
        Authorization: authHeader,
      },
    });
    if (!authResponse.ok) return json({ error: "Invalid login session." }, 401);

    const authUser = await authResponse.json();
    const userId = String(authUser.id ?? "").replaceAll("-", "_");
    if (!userId) return json({ error: "User ID is missing." }, 400);

    const body = await req.json().catch(() => ({}));
    const roomId = String(body.room_id ?? "").trim();
    if (!roomId) return json({ error: "Room ID is required." }, 400);

    const token = await generateToken04(appId, userId, serverSecret, 3600);
    return json({ token, app_id: appId, user_id: userId, expires_in: 3600 });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : "Token generation failed." }, 500);
  }
});
