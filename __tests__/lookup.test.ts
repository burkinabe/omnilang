import { LookupError, lookupWord, validateEntry } from '../src/services/lookup';
import { entry } from './helpers';

const req = { term: 'كتاب', language: 'ar', translationLanguage: 'fr' };
const ok = (body: unknown) => ({ ok: true, status: 200, json: async () => body }) as Response;
const fail = (status: number) => ({ ok: false, status, json: async () => ({}) }) as Response;
const opts = (f: jest.Mock) => ({ baseUrl: 'http://x/', fetchImpl: f as unknown as typeof fetch });

describe('validateEntry', () => {
  test('accepts a valid entry and nulls empty transliteration', () => {
    expect(validateEntry({ ...entry(), transliteration: '' }).transliteration).toBeNull();
  });
  test.each([
    ['null', null],
    ['no translation', { ...entry(), translation: '' }],
    ['no examples', { ...entry(), examples: [] }],
    ['bad example', { ...entry(), examples: [{ text: 'a' }] }],
  ])('rejects %s', (_n, data) => {
    expect(() => validateEntry(data)).toThrow(LookupError);
  });
});

describe('lookupWord', () => {
  test('posts to /lookup and returns validated entry', async () => {
    const f = jest.fn().mockResolvedValue(ok(entry()));
    expect((await lookupWord(req, opts(f))).translation).toBe('livre');
    expect(f.mock.calls[0][0]).toBe('http://x/lookup');
    expect(JSON.parse(f.mock.calls[0][1].body)).toEqual(req);
  });
  test('retries once on server error then succeeds', async () => {
    const f = jest.fn().mockResolvedValueOnce(fail(502)).mockResolvedValueOnce(ok(entry()));
    await lookupWord(req, opts(f));
    expect(f).toHaveBeenCalledTimes(2);
  });
  test('network failure throws kind=network after retry', async () => {
    const f = jest.fn().mockRejectedValue(new Error('offline'));
    await expect(lookupWord(req, opts(f))).rejects.toMatchObject({ kind: 'network' });
    expect(f).toHaveBeenCalledTimes(2);
  });
  test('invalid payload is not retried', async () => {
    const f = jest.fn().mockResolvedValue(ok({ term: 'x' }));
    await expect(lookupWord(req, opts(f))).rejects.toMatchObject({ kind: 'invalid' });
    expect(f).toHaveBeenCalledTimes(1);
  });
});
