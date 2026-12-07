import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/languages.dart';
import '../../models/word.dart';

final FlutterTts tts = FlutterTts();

bool _ttsConfigured = false;

/// Speaks [text]; completes when speech ends (or is stopped). Rate: 0.5 is normal speed.
Future<void> speak(String text, String localeCode, {double rate = 0.5}) async {
  if (!_ttsConfigured) {
    await tts.awaitSpeakCompletion(true);
    _ttsConfigured = true;
  }
  await tts.stop();
  await tts.setLanguage(localeCode);
  await tts.setSpeechRate(rate);
  await tts.speak(text);
}

class WordCard extends StatelessWidget {
  const WordCard({super.key, required this.word});
  final Word word;

  @override
  Widget build(BuildContext context) {
    final lang = languageByCode(word.language);
    final dir = lang.rtl ? TextDirection.rtl : TextDirection.ltr;
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(word.term, textDirection: dir, style: t.headlineLarge?.copyWith(fontWeight: FontWeight.w600)),
              ),
              IconButton(
                tooltip: 'Écouter la prononciation',
                icon: const Icon(Icons.volume_up),
                onPressed: () => speak(word.term, lang.ttsLocale),
              ),
            ]),
            if (word.transliteration != null)
              Text(word.transliteration!, style: t.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
            const SizedBox(height: 4),
            Text(word.translation, style: t.titleLarge),
            const SizedBox(height: 12),
            Text('Contexte', style: t.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            Text(word.context),
            const SizedBox(height: 12),
            Text('Exemples', style: t.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            for (final e in word.examples)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: double.infinity, child: Text(e.text, textDirection: dir, style: t.titleMedium)),
                  Text(e.translation, style: t.bodyMedium),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
