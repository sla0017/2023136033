/**
 * 신구대 식단 CORS 프록시 – Vercel Serverless Function
 * URL: https://your-project.vercel.app/api/proxy
 */

const SHINGU_API_BASE = 'https://www.shingu.ac.kr/ajaxf/FR_BST_SVC';
const ALLOWED = ['BistroCarteInfo.do', 'BistroInfo.do'];

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Accept',
  'Access-Control-Max-Age': '86400',
};

// Vercel의 자동 body 파싱 비활성화 → raw body를 그대로 전달
export const config = {
  api: { bodyParser: false },
};

// raw body를 Buffer로 읽기
async function getRawBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf-8')));
    req.on('error', reject);
  });
}

export default async function handler(req, res) {
  // CORS 헤더 항상 설정
  Object.entries(CORS_HEADERS).forEach(([k, v]) => res.setHeader(k, v));

  // Preflight
  if (req.method === 'OPTIONS') {
    return res.status(204).end();
  }

  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method Not Allowed' });
  }

  // ?e=BistroCarteInfo.do 형태로 엔드포인트 받기
  const endpoint = req.query.e;

  if (!endpoint || !ALLOWED.includes(endpoint)) {
    return res.status(404).json({ error: 'Not Found' });
  }

  try {
    const rawBody = await getRawBody(req);

    const upstream = await fetch(`${SHINGU_API_BASE}/${endpoint}`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
        Accept: 'application/json, text/javascript, */*; q=0.01',
        'X-Requested-With': 'XMLHttpRequest',
        Referer: 'https://www.shingu.ac.kr/cms/FR_CON/index.do?MENU_ID=1630',
        Origin: 'https://www.shingu.ac.kr',
        'User-Agent':
          'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile Safari/537.36',
      },
      body: rawBody,
    });

    const data = await upstream.text();
    const contentType =
      upstream.headers.get('content-type') ?? 'application/json';

    return res
      .status(upstream.status)
      .setHeader('Content-Type', contentType)
      .send(data);
  } catch (e) {
    return res
      .status(502)
      .json({ error: '학교 서버 연결 실패', detail: String(e) });
  }
}
