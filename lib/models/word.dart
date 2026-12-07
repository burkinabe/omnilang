class Example {
  const Example(this.text, this.translation);
  final String text;
  final String translation;

  Map<String, dynamic> toJson() => {'text': text, 'translation': translation};
}

/// Content returned by the LLM lookup (validated).
class LookupEntry {
  const LookupEntry({
    required this.term,
    required this.translation,
    required this.transliteration,
    required this.context,
    required this.examples,
  });
  final String term;
  final String translation;
  final String? transliteration;
  final String context;
  final List<Example> examples;
}

class Word {
  const Word({
    required this.id,
    required this.term,
    required this.normalizedTerm,
    required this.language,
    required this.translationLanguage,
    required this.translation,
    required this.transliteration,
    required this.context,
    required this.examples,
    required this.createdAt,
    this.ease = 2.5,
    this.interval = 0,
    int? dueAt,
    this.lastReviewedAt,
  }) : dueAt = dueAt ?? createdAt;
  final int id;
  final String term;
  final String normalizedTerm;
  final String language;
  final String translationLanguage;
  final String translation;
  final String? transliteration;
  final String context;
  final List<Example> examples;
  final int createdAt;

  // Spaced repetition state (phase 2)
  final double ease;
  final int interval;
  final int dueAt;
  final int? lastReviewedAt;
}

class Settings {
  const Settings({this.targetLanguage = 'ar', this.translationLanguage = 'fr'});
  final String targetLanguage;
  final String translationLanguage;

  Settings copyWith({String? targetLanguage, String? translationLanguage}) => Settings(
        targetLanguage: targetLanguage ?? this.targetLanguage,
        translationLanguage: translationLanguage ?? this.translationLanguage,
      );
}

class VoiceNote {
  const VoiceNote({
    required this.id,
    required this.wordId,
    required this.file,
    required this.durationMs,
    required this.createdAt,
    this.exampleIndex,
  });
  final int id;
  final int wordId;

  /// File name inside the voice-notes directory.
  final String file;
  final int durationMs;
  final int createdAt;

  /// null for a word voice note; index into Word.examples for a shadowing take.
  final int? exampleIndex;
}

class ShadowSentence {
  const ShadowSentence({
    required this.wordId,
    required this.exampleIndex,
    required this.term,
    required this.language,
    required this.text,
    required this.translation,
    required this.takes,
  });
  final int wordId;
  final int exampleIndex;
  final String term;
  final String language;
  final String text;
  final String translation;
  final int takes;
}
