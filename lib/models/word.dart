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
  });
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
