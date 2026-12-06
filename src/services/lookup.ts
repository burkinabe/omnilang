import type { LookupEntry } from '../types/word';

export class LookupError extends Error {
  constructor(message: string, readonly kind: 'network' | 'server' | 'invalid') {
    super(message);
    this.name = 'LookupError';
  }
}

export type LookupRequest = { term: string; language: string; translationLanguage: string };

export type LookupOptions = {
  baseUrl: string;
  fetchImpl?: typeof fetch;
  timeoutMs?: number;
  retries?: number;
};

const str = (v: unknown): v is string => typeof v === 'string' && v.trim().length > 0;

/** Validates the untrusted JSON returned by the proxy. Throws LookupError('invalid'). */
export function validateEntry(data: unknown): LookupEntry {
  const d = data as Record<string, unknown> | null;
  if (!d || typeof d !== 'object') throw new LookupError('Réponse invalide', 'invalid');
  if (!str(d.term) || !str(d.translation) || !str(d.context)) {
    throw new LookupError('Réponse incomplète (terme, traduction ou contexte manquant)', 'invalid');
  }
  if (!Array.isArray(d.examples) || d.examples.length === 0) {
    throw new LookupError('Aucun exemple dans la réponse', 'invalid');
  }
  const examples = d.examples.slice(0, 5).map((e) => {
    const ex = e as Record<string, unknown> | null;
    if (!ex || !str(ex.text) || !str(ex.translation)) {
      throw new LookupError('Exemple invalide', 'invalid');
    }
    return { text: ex.text.trim(), translation: ex.translation.trim() };
  });
  const translit = str(d.transliteration) ? d.transliteration.trim() : null;
  return {
    term: d.term.trim(),
    translation: d.translation.trim(),
    transliteration: translit,
    context: d.context.trim(),
    examples,
  };
}

async function attempt(req: LookupRequest, o: Required<Omit<LookupOptions, 'retries'>>): Promise<LookupEntry> {
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), o.timeoutMs);
  let res: Response;
  try {
    res = await o.fetchImpl(`${o.baseUrl.replace(/\/$/, '')}/lookup`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(req),
      signal: ctrl.signal,
    });
  } catch {
    throw new LookupError('Impossible de joindre le serveur (connexion ou délai dépassé)', 'network');
  } finally {
    clearTimeout(timer);
  }
  if (!res.ok) throw new LookupError(`Erreur du serveur (${res.status})`, 'server');
  let json: unknown;
  try {
    json = await res.json();
  } catch {
    throw new LookupError('Réponse illisible', 'invalid');
  }
  return validateEntry(json);
}

/** Calls the proxy; retries on network/server errors only. */
export async function lookupWord(req: LookupRequest, options: LookupOptions): Promise<LookupEntry> {
  const o = {
    baseUrl: options.baseUrl,
    fetchImpl: options.fetchImpl ?? fetch,
    timeoutMs: options.timeoutMs ?? 20000,
  };
  const retries = options.retries ?? 1;
  let last: LookupError | undefined;
  for (let i = 0; i <= retries; i++) {
    try {
      return await attempt(req, o);
    } catch (e) {
      if (!(e instanceof LookupError)) throw e;
      last = e;
      if (e.kind === 'invalid') break;
    }
  }
  throw last!;
}
