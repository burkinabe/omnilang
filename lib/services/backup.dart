import 'dart:convert';

import '../core/normalize.dart';
import '../core/sm2.dart';
import '../data/word_repository.dart';
import '../models/word.dart';

const backupVersion = 1;

class BackupReview {
  const BackupReview(this.grade, this.reviewedAt);
  final Grade grade;
  final int reviewedAt;
}

class BackupWord {
  const BackupWord({
    required this.term,
    required this.language,
    required this.translationLanguage,
    required this.translation,
    required this.transliteration,
    required this.context,
    required this.examples,
    required this.createdAt,
    required this.ease,
    required this.interval,
    required this.dueAt,
    required this.lastReviewedAt,
    required this.reviews,
  });
  final String term;
  final String language;
  final String translationLanguage;
  final String translation;
  final String? transliteration;
  final String context;
  final List<Example> examples;
  final int createdAt;
  final double ease;
  final int interval;
  final int dueAt;
  final int? lastReviewedAt;
  final List<BackupReview> reviews;

  Map<String, Object?> toJson() => {
        'term': term,
        'language': language,
        'translationLanguage': translationLanguage,
        'translation': translation,
        'transliteration': transliteration,
        'context': context,
        'examples': [for (final e in examples) e.toJson()],
        'createdAt': createdAt,
        'ease': ease,
        'interval': interval,
        'dueAt': dueAt,
        'lastReviewedAt': lastReviewedAt,
        'reviews': [for (final r in reviews) {'grade': r.grade.name, 'reviewedAt': r.reviewedAt}],
      };
}

class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ImportResult {
  const ImportResult(this.added, this.skipped);
  final int added;
  final int skipped;
}

/// Serializes the whole dictionary (words, SRS state, review history) as JSON text. No audio.
Future<String> buildBackup(WordRepository repo, [int? now]) async {
  final settings = await repo.getSettings();
  final reminder = await repo.getReminderSettings();
  return const JsonEncoder.withIndent('  ').convert({
    'app': 'omnilang',
    'version': backupVersion,
    'exportedAt': now ?? DateTime.now().millisecondsSinceEpoch,
    // Informational only: never applied on import.
    'settings': {'targetLanguage': settings.targetLanguage, 'translationLanguage': settings.translationLanguage},
    'reminder': {'enabled': reminder.enabled, 'hour': reminder.hour, 'minute': reminder.minute},
    'words': [for (final w in await repo.exportWords()) w.toJson()],
  });
}

bool _str(Object? v) => v is String && v.trim().isNotEmpty;
bool _num(Object? v) => v is num && v.isFinite;

/// Parses and validates untrusted backup text. Throws [BackupException] with a readable message.
List<BackupWord> parseBackup(String text) {
  Object? data;
  try {
    data = jsonDecode(text);
  } on FormatException {
    throw BackupException("Ce fichier n'est pas un JSON valide.");
  }
  if (data is! Map || data['app'] != 'omnilang' || data['words'] is! List) {
    throw BackupException("Ce fichier n'est pas une sauvegarde Omnilang.");
  }
  if (data['version'] != backupVersion) {
    throw BackupException('Version de sauvegarde non prise en charge (${data['version']}).');
  }
  final words = data['words'] as List;
  return [
    for (var i = 0; i < words.length; i++) _parseWord(words[i], i),
  ];
}

BackupWord _parseWord(Object? raw, int i) {
  BackupException bad() => BackupException('Mot n°${i + 1} invalide dans la sauvegarde.');
  if (raw is! Map ||
      !_str(raw['term']) ||
      !_str(raw['language']) ||
      !_str(raw['translationLanguage']) ||
      !_str(raw['translation']) ||
      !_str(raw['context']) ||
      raw['examples'] is! List ||
      !_num(raw['createdAt']) ||
      !_num(raw['ease']) ||
      !_num(raw['interval']) ||
      !_num(raw['dueAt'])) {
    throw bad();
  }
  final examples = [
    for (final e in raw['examples'] as List)
      if (e is Map && _str(e['text']) && _str(e['translation'])) Example(e['text'] as String, e['translation'] as String) else throw bad(),
  ];
  final reviews = [
    for (final r in (raw['reviews'] is List ? raw['reviews'] as List : const []))
      if (r is Map && Grade.values.any((g) => g.name == r['grade']) && _num(r['reviewedAt']))
        BackupReview(Grade.values.byName(r['grade'] as String), (r['reviewedAt'] as num).toInt())
      else
        throw bad(),
  ];
  return BackupWord(
    term: raw['term'] as String,
    language: raw['language'] as String,
    translationLanguage: raw['translationLanguage'] as String,
    translation: raw['translation'] as String,
    transliteration: _str(raw['transliteration']) ? raw['transliteration'] as String : null,
    context: raw['context'] as String,
    examples: examples,
    createdAt: (raw['createdAt'] as num).toInt(),
    ease: (raw['ease'] as num).toDouble() < minEase ? minEase : (raw['ease'] as num).toDouble(),
    interval: (raw['interval'] as num).round().clamp(0, 1 << 30),
    dueAt: (raw['dueAt'] as num).toInt(),
    lastReviewedAt: _num(raw['lastReviewedAt']) ? (raw['lastReviewedAt'] as num).toInt() : null,
    reviews: reviews,
  );
}

/// Merges a backup: existing words (same language + normalized term) are kept untouched. All-or-nothing.
Future<ImportResult> importBackup(WordRepository repo, String text) async {
  final words = parseBackup(text);
  return repo.importWords([for (final w in words) (w, normalizeTerm(w.term))]);
}
