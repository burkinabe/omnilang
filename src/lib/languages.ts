export type Language = { code: string; name: string; ttsLocale: string; rtl: boolean };

export const LANGUAGES: Language[] = [
  { code: 'ar', name: 'Arabe', ttsLocale: 'ar-SA', rtl: true },
  { code: 'fr', name: 'Français', ttsLocale: 'fr-FR', rtl: false },
  { code: 'en', name: 'Anglais', ttsLocale: 'en-US', rtl: false },
  { code: 'es', name: 'Espagnol', ttsLocale: 'es-ES', rtl: false },
  { code: 'de', name: 'Allemand', ttsLocale: 'de-DE', rtl: false },
  { code: 'it', name: 'Italien', ttsLocale: 'it-IT', rtl: false },
  { code: 'pt', name: 'Portugais', ttsLocale: 'pt-PT', rtl: false },
  { code: 'tr', name: 'Turc', ttsLocale: 'tr-TR', rtl: false },
  { code: 'ru', name: 'Russe', ttsLocale: 'ru-RU', rtl: false },
  { code: 'ja', name: 'Japonais', ttsLocale: 'ja-JP', rtl: false },
  { code: 'zh', name: 'Chinois', ttsLocale: 'zh-CN', rtl: false },
  { code: 'ko', name: 'Coréen', ttsLocale: 'ko-KR', rtl: false },
];

export function getLanguage(code: string): Language {
  return LANGUAGES.find((l) => l.code === code) ?? LANGUAGES[0];
}
