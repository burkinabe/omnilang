// Minimal proxy: keeps the Anthropic API key off the device.
// Usage: ANTHROPIC_API_KEY=... node server/index.mjs   (PORT defaults to 8787)
import http from 'node:http';

const PORT = Number(process.env.PORT ?? 8787);
const KEY = process.env.ANTHROPIC_API_KEY;
const MODEL = process.env.OMNILANG_MODEL ?? 'claude-haiku-5-5';
const LANG = { ar: 'arabe', fr: 'français', en: 'anglais', es: 'espagnol', de: 'allemand', it: 'italien',
  pt: 'portugais', tr: 'turc', ru: 'russe', ja: 'japonais', zh: 'chinois', ko: 'coréen' };

if (!KEY) {
  console.error('ANTHROPIC_API_KEY is required');
  process.exit(1);
}

function prompt({ term, language, translationLanguage }) {
  const target = LANG[language], tr = LANG[translationLanguage];
  return `Tu es un dictionnaire pour apprenants. Mot ou expression en ${target} : "${term}".
Réponds UNIQUEMENT par un objet JSON (sans markdown) de la forme :
{"term": forme canonique du mot en ${target} (avec voyelles/diacritiques utiles),
 "translation": traduction en ${tr},
 "transliteration": translittération latine, ou null si l'écriture est déjà latine,
 "context": 1 à 2 phrases en ${tr} sur le contexte d'emploi (registre, nuances, quand l'utiliser),
 "examples": [2 ou 3 objets {"text": phrase en ${target}, "translation": traduction en ${tr}}]}`;
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let data = '';
    req.on('data', (c) => { data += c; if (data.length > 10_000) reject(new Error('too large')); });
    req.on('end', () => resolve(data));
    req.on('error', reject);
  });
}

const send = (res, status, body) => {
  res.writeHead(status, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify(body));
};

http.createServer(async (req, res) => {
  if (req.method !== 'POST' || req.url !== '/lookup') return send(res, 404, { error: 'not found' });
  try {
    const body = JSON.parse(await readBody(req));
    const { term, language, translationLanguage } = body;
    if (typeof term !== 'string' || !term.trim() || term.length > 100 || !LANG[language] || !LANG[translationLanguage]) {
      return send(res, 400, { error: 'invalid request' });
    }
    const r = await fetch('https://api.anthropic.com/v1/messages', {
      method: 'POST',
      headers: { 'x-api-key': KEY, 'anthropic-version': '2023-06-01', 'content-type': 'application/json' },
      body: JSON.stringify({ model: MODEL, max_tokens: 800, messages: [{ role: 'user', content: prompt(body) }] }),
    });
    if (!r.ok) return send(res, 502, { error: `upstream ${r.status}` });
    const data = await r.json();
    const text = data.content?.find((b) => b.type === 'text')?.text ?? '';
    const json = text.slice(text.indexOf('{'), text.lastIndexOf('}') + 1);
    send(res, 200, JSON.parse(json));
  } catch {
    send(res, 502, { error: 'bad upstream response' });
  }
}).listen(PORT, () => console.log(`Omnilang proxy on :${PORT}`));
