class Language {
  const Language(this.code, this.name, this.ttsLocale, {this.rtl = false});
  final String code;
  final String name;
  final String ttsLocale;
  final bool rtl;
}

const languages = <Language>[
  Language('ar', 'Arabe', 'ar-SA', rtl: true),
  Language('fr', 'Français', 'fr-FR'),
  Language('en', 'Anglais', 'en-US'),
  Language('es', 'Espagnol', 'es-ES'),
  Language('de', 'Allemand', 'de-DE'),
  Language('it', 'Italien', 'it-IT'),
  Language('pt', 'Portugais', 'pt-PT'),
  Language('tr', 'Turc', 'tr-TR'),
  Language('ru', 'Russe', 'ru-RU'),
  Language('ja', 'Japonais', 'ja-JP'),
  Language('zh', 'Chinois', 'zh-CN'),
  Language('ko', 'Coréen', 'ko-KR'),
];

Language languageByCode(String code) =>
    languages.firstWhere((l) => l.code == code, orElse: () => languages.first);
