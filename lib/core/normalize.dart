// Arabic diacritics (harakat), superscript alef and tatweel.
final _arabicMarks = RegExp('[\u064B-\u065F\u0670\u0640]');
final _spaces = RegExp(r'\s+');

/// Canonical form used to detect duplicates: no Arabic marks, lowercase, single spaces.
String normalizeTerm(String term) =>
    term.replaceAll(_arabicMarks, '').toLowerCase().replaceAll(_spaces, ' ').trim();
