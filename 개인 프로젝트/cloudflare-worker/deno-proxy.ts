/**
 * 신구대 식단 CORS 프록시 – Deno Deploy
 * https://deno.com/deploy 에서 GitHub 로그인 후 붙여넣기만 하면 됩니다.
 */

const SHINGU_API_BASE = "https://www.shingu.ac.kr/ajax/FR_BST_SVC";
const ALLOWED = new Set(["BistroCarteInfo.do", "BistroInfo.do"]);

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Accept",
  "Access-Control-Max-Age": "86400",
};

Deno.serve(async (req: Request) => {
  // Preflight
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS });
  }

  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405, headers: CORS });
  }

  const path = new URL(req.url).pathname.replace(/^\/+/, "");

  if (!ALLOWED.has(path)) {
    return new Response("Not Found", { status: 404, headers: CORS });
  }

  try {
    const body = await req.text();

    const upstream = await fetch(`${SHINGU_API_BASE}/${path}`, {
      method: "POST",
      headers: {
        "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8",
        "Accept": "application/json, text/javascript, */*; q=0.01",
        "X-Requested-With": "XMLHttpRequest",
        "Referer": "https://www.shingu.ac.kr/cms/FR_CON/index.do?MENU_ID=1630",
        "Origin": "https://www.shingu.ac.kr",
        "User-Agent":
          "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile Safari/537.36",
      },
      body,
    });

    const resBody = await upstream.arrayBuffer();

    return new Response(resBody, {
      status: upstream.status,
      headers: {
        ...CORS,
        "Content-Type":
          upstream.headers.get("Content-Type") ?? "application/json",
      },
    });
  } catch (e) {
    return new Response(
      JSON.stringify({ error: "학교 서버 연결 실패", detail: String(e) }),
      { status: 502, headers: { ...CORS, "Content-Type": "application/json" } }
    );
  }
});
