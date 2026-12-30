/**
 * Free Cloudflare Worker for ImageKit client-side upload authentication & deletion.
 *
 * Setup (2 minutes, 100% Free, No Credit Card):
 * 1. Create a Worker at https://dash.cloudflare.com -> Workers & Pages -> Create Worker.
 * 2. Paste this entire file and Deploy.
 * 3. Go to Worker Settings -> Variables and Secrets -> Add Secret:
 *      Name:  IMAGEKIT_PRIVATE_KEY
 *      Value: <your ImageKit Private Key from Developer Options>
 * 4. Copy your Worker URL (e.g. https://imagekit-auth.<name>.workers.dev)
 *    and paste it into lib/services/imagekit_service.dart -> authEndpoint.
 */

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
};

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    if (!env.IMAGEKIT_PRIVATE_KEY) {
      return jsonResponse({ error: "IMAGEKIT_PRIVATE_KEY secret not set" }, 500);
    }

    const url = new URL(request.url);

    // POST /delete -> deletes an image by fileId
    if (request.method === "POST" && url.pathname.endsWith("/delete")) {
      try {
        const { fileId } = await request.json();
        if (!fileId) {
          return jsonResponse({ error: "fileId is required" }, 400);
        }

        const auth = btoa(`${env.IMAGEKIT_PRIVATE_KEY}:`);
        const res = await fetch(`https://api.imagekit.io/v1/files/${encodeURIComponent(fileId)}`, {
          method: "DELETE",
          headers: { Authorization: `Basic ${auth}` },
        });

        return jsonResponse({ ok: res.ok, status: res.status }, res.ok ? 200 : res.status);
      } catch (err) {
        return jsonResponse({ error: err.message }, 500);
      }
    }

    // GET / -> returns { token, expire, signature } for ImageKit upload
    const token = crypto.randomUUID();
    const expire = Math.floor(Date.now() / 1000) + 1800; // valid for 30 minutes
    const signature = await hmacSha1Hex(env.IMAGEKIT_PRIVATE_KEY, token + expire);

    return jsonResponse({ token, expire, signature }, 200);
  },
};

async function hmacSha1Hex(secret, message) {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-1" },
    false,
    ["sign"]
  );
  const sigBuffer = await crypto.subtle.sign("HMAC", key, enc.encode(message));
  return Array.from(new Uint8Array(sigBuffer))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function jsonResponse(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json",
      ...CORS_HEADERS,
    },
  });
}

