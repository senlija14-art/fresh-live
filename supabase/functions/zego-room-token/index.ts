
const ZEGO_APP_ID = 169319773;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}

function concatBytes(...arrays: Uint8Array[]): Uint8Array {
  const length = arrays.reduce((sum, array) => sum + array.length, 0);
  const result = new Uint8Array(length);
  let offset = 0;

  for (const array of arrays) {
    result.set(array, offset);
    offset += array.length;
  }

  return result;
}

function uint16(value: number): Uint8Array {
  const output = new Uint8Array(2);
  new DataView(output.buffer).setUint16(0, value, false);
  return output;
}

function uint64(value: number): Uint8Array {
  const output = new Uint8Array(8);
  new DataView(output.buffer).setBigUint64(0, BigInt(value), false);
  return output;
}

function base64(bytes: Uint8Array): string {
  let binary = "";

  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }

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

  const plain = new TextEncoder().encode(
    JSON.stringify(tokenPayload),
  );

  const encryptedBuffer = await crypto.subtle.encrypt(
    {
      name: "AES-CBC",
      iv,
    },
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
    return new Response("ok", {
      headers: corsHeaders,
    });
  }

  if (req.method !== "POST") {
    return json(
      { error: "Method not allowed." },
      405,
    );
  }

  try {
    const serverSecret =
      Deno.env.get("ZEGO_SERVER_SECRET") ?? "";

    if (!serverSecret) {
      return json(
        { error: "ZEGO_SERVER_SECRET is not configured." },
        500,
      );
    }

    if (new TextEncoder().encode(serverSecret).length !== 32) {
      return json(
        {
          error:
            "ZEGO_SERVER_SECRET must be exactly 32 bytes.",
        },
        500,
      );
    }

    const authHeader = req.headers.get("Authorization");

    if (!authHeader?.startsWith("Bearer ")) {
      return json(
        { error: "Sign-in required." },
        401,
      );
    }

    const supabaseUrl =
      Deno.env.get("SUPABASE_URL") ?? "";

    const supabaseAnonKey =
      Deno.env.get("SUPABASE_ANON_KEY") ?? "";

    if (!supabaseUrl || !supabaseAnonKey) {
      return json(
        { error: "Supabase configuration is missing." },
        500,
      );
    }

    const authResponse = await fetch(
      `${supabaseUrl}/auth/v1/user`,
      {
        method: "GET",
        headers: {
          apikey: supabaseAnonKey,
          Authorization: authHeader,
        },
      },
    );

    if (!authResponse.ok) {
      return json(
        { error: "Invalid login session." },
        401,
      );
    }

    const authUser = await authResponse.json();

    // UUID hyphen বাদ দিয়ে Flutter-এর সঙ্গে একই 32-character ID।
    const userId = String(authUser.id ?? "")
      .trim()
      .replaceAll("-", "");

    if (
      !userId ||
      userId.length > 32 ||
      !/^[A-Za-z0-9_]+$/.test(userId)
    ) {
      return json(
        {
          error:
            "Invalid ZEGOCLOUD user ID. Expected 1-32 safe characters.",
        },
        400,
      );
    }

    let body: Record<string, unknown>;

    try {
      body = await req.json();
    } catch {
      return json(
        { error: "Invalid request body." },
        400,
      );
    }

    const roomId = String(body.room_id ?? "").trim();

    if (!roomId) {
      return json(
        { error: "Room ID is required." },
        400,
      );
    }

    const token = await generateToken04(
      ZEGO_APP_ID,
      userId,
      serverSecret,
      3600,
    );

    return json({
      token,
      app_id: ZEGO_APP_ID,
      user_id: userId,
      room_id: roomId,
      expires_in: 3600,
    });
  } catch (error) {
    return json(
      {
        error:
          error instanceof Error
            ? error.message
            : "Token generation failed.",
      },
      500,
    );
  }
});
