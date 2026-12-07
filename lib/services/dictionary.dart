import '../core/normalize.dart';
import '../data/word_repository.dart';
import '../models/word.dart';
import 'lookup.dart';

class DictionaryResult {
  const DictionaryResult(this.word, {required this.fromCache});
  final Word word;
  final bool fromCache;
}

class EmptyTermException implements Exception {
  @override
  String toString() => 'Saisis un mot à rechercher';
}

/// Returns the stored card if present (no network), otherwise looks it up and saves it.
/// Nothing is saved if the lookup fails.
Future<DictionaryResult> searchWord(
  String rawTerm,
  Settings settings,
  WordRepository repo,
  Future<LookupEntry> Function(LookupRequest) lookup,
) async {
  final term = rawTerm.trim();
  final normalized = normalizeTerm(term);
  if (normalized.isEmpty) throw EmptyTermException();

  final existing = await repo.findByNormalizedTerm(settings.targetLanguage, normalized);
  if (existing != null) return DictionaryResult(existing, fromCache: true);

  final entry = await lookup(LookupRequest(
    term: term,
    language: settings.targetLanguage,
    translationLanguage: settings.translationLanguage,
  ));
  // The LLM may return a canonical form of the term; key on both to avoid duplicates.
  final canonical = normalizeTerm(entry.term);
  if (canonical.isNotEmpty && canonical != normalized) {
    final dup = await repo.findByNormalizedTerm(settings.targetLanguage, canonical);
    if (dup != null) return DictionaryResult(dup, fromCache: true);
  }
  final word = await repo.create(
    entry,
    normalizedTerm: canonical.isEmpty ? normalized : canonical,
    language: settings.targetLanguage,
    translationLanguage: settings.translationLanguage,
  );
  return DictionaryResult(word, fromCache: false);
}
