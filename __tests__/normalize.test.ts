import { normalizeTerm } from '../src/lib/normalize';

test('strips Arabic diacritics and tatweel', () => {
  expect(normalizeTerm('كِتَابٌ')).toBe('كتاب');
  expect(normalizeTerm('كتــاب')).toBe('كتاب');
});
test('lowercases, trims and collapses spaces', () => {
  expect(normalizeTerm('  Hello   World ')).toBe('hello world');
});
