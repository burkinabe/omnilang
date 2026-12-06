// Arabic diacritics (harakat), superscript alef and tatweel.
const ARABIC_MARKS = /[\u064B-\u065F\u0670\u0640]/g;

/** Canonical form used to detect duplicates: NFKC, no Arabic marks, lowercase, single spaces. */
export function normalizeTerm(term: string): string {
  return term
    .normalize('NFKC')
    .replace(ARABIC_MARKS, '')
    .toLowerCase()
    .replace(/\s+/g, ' ')
    .trim();
}
