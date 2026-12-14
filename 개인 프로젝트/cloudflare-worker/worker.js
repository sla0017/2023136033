/**
 * Shingu Cafeteria CORS Proxy – Cloudflare Worker
 *
 * 신구대 학교 식단 API를 Flutter 웹 앱에서 사용할 수 있도록
 * CORS 헤더를 붙여서 중계해 주는 Cloudflare Worker입니다.
 *
 * 허용 엔드포인트:
 *   POST /BistroCarteInfo.do  → 식단 조회
 *   POST /BistroInfo.do       → 식당 목록 조회
 */

const SHINGU_API_BASE = 'https://www.shingu.ac.kr/ajax/FR_BST_SVC';

// 허용할 엔드포인트 화이트리스트 (보안)
const ALLOWED_PATHS = new Set(['BistroCarteInfo.do', 'BistroInfo.do']);

// CORS 응답 헤더
const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Accept',
  'Access-Control-Max-Age': '86400',
};

export default {
  async fetch(request, env, ctx) {
    // Preflight (OPTIONS) 처리
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    if (request.method !== 'POST') {
      return new Response('Method Not Allowed', {
        status: 405,
        headers: CORS_HEADERS,
      });
    }

    const url = new URL(request.url);
    // /BistroCarteInfo.do 또는 /BistroInfo.do 형태로 들어옴
    const pathPart = url.pathname.replace(/^\/+/, '');

    if (!ALLOWED_PATHS.has(pathPart)) {
      return new Response('Not Found', {
        status: 404,
        headers: CORS_HEADERS,
      });
    }

    const targetUrl = `${SHINGU_API_BASE}/${pathPart}`;

    try {
      const body = await request.text();

      const upstream = await fetch(targetUrl, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
          'Accept': 'application/json, text/javascript, */*; q=0.01',
          'X-Requested-With': 'XMLHttpRequest',
          'Referer': 'https://www.shingu.ac.kr/cms/FR_CON/index.do?MENU_ID=1630',
          'Origin': 'https://www.shingu.ac.kr',
          'User-Agent':
            'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
        },
        body: body,
      });

      const responseBody = await upstream.arrayBuffer();

      return new Response(responseBody, {
        status: upstream.status,
        headers: {
          ...CORS_HEADERS,
          'Content-Type':
            upstream.headers.get('Content-Type') || 'application/json',
        },
      });
    } catch (err) {
      return new Response(
        JSON.stringify({ error: '학교 서버 연결 실패', detail: err.message }),
        {
          status: 502,
          headers: { ...CORS_HEADERS, 'Content-Type': 'application/json' },
        }
      );
    }
  },
};
