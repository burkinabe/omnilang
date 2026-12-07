import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omnilang/services/lookup.dart';

const req = LookupRequest(term: 'كتاب', language: 'ar', translationLanguage: 'fr');

Map<String, Object?> validJson([Map<String, Object?> over = const {}]) => {
      'term': 'كتاب',
      'translation': 'livre',
      'transliteration': 'kitāb',
      'context': 'Nom courant.',
      'examples': [
        {'text': 'هذا كتاب', 'translation': 'Ceci est un livre'},
      ],
      ...over,
    };

http.Response reply(String text) =>
    http.Response(jsonEncode({'content': [{'type': 'text', 'text': text}]}), 200, headers: {'content-type': 'application/json'});

Matcher lookupError(LookupErrorKind k) => throwsA(isA<LookupException>().having((e) => e.kind, 'kind', k));

void main() {
  group('validateEntry', () {
    test('accepts a valid entry and nulls empty transliteration', () {
      expect(validateEntry(validJson({'transliteration': ''})).transliteration, isNull);
    });
    for (final bad in <String, Object?>{
      'null': null,
      'no translation': validJson({'translation': ''}),
      'no examples': validJson({'examples': []}),
      'bad example': validJson({'examples': [{'text': 'a'}]}),
    }.entries) {
      test('rejects ${bad.key}', () {
        expect(() => validateEntry(bad.value), lookupError(LookupErrorKind.invalid));
      });
    }
  });

  group('extractJson / buildPrompt', () {
    test('extracts JSON surrounded by prose or code fences', () {
      expect(extractJson('Voici:\n```json\n{"a":1}\n```'), {'a': 1});
    });
    test('throws on text without JSON', () {
      expect(() => extractJson('désolé'), lookupError(LookupErrorKind.invalid));
    });
    test('prompt names both languages and quotes the term safely', () {
      final p = buildPrompt(const LookupRequest(term: 'a"b', language: 'ar', translationLanguage: 'fr'));
      expect(p, contains('arabe'));
      expect(p, contains('français'));
      expect(p, contains(r'"a\"b"'));
    });
  });

  group('lookupWord (gemini)', () {
    test('calls Gemini with the key header and parses candidates', () async {
      late http.Request seen;
      final client = MockClient((r) async {
        seen = r;
        return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [{'text': jsonEncode(validJson())}]
                  }
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      });
      final e = await lookupWord(req, apiKey: 'AIza-test', provider: AiProvider.gemini, client: client);
      expect(e.translation, 'livre');
      expect(seen.url.toString(), contains('generativelanguage.googleapis.com'));
      expect(seen.url.toString(), contains('gemini-3.5-flash-lite:generateContent'));
      expect(seen.headers['x-goog-api-key'], 'AIza-test');
      expect(seen.headers.containsKey('x-api-key'), isFalse);
    });

    test('invalid key (400 API key not valid) is reported as auth', () async {
      final client = MockClient((_) async => http.Response('{"error":{"message":"API key not valid. Please pass a valid API key."}}', 400));
      await expectLater(lookupWord(req, apiKey: 'k', provider: AiProvider.gemini, client: client), lookupError(LookupErrorKind.auth));
    });

    test('quota error surfaces the service message', () async {
      final client = MockClient((_) async => http.Response('{"error":{"message":"Quota exceeded"}}', 429));
      await expectLater(
        lookupWord(req, apiKey: 'k', provider: AiProvider.gemini, client: client, retries: 0),
        throwsA(isA<LookupException>().having((e) => e.message, 'message', contains('Quota exceeded'))),
      );
    });
  });

  group('lookupWord', () {
    test('calls the Claude API with the key and returns a validated entry', () async {
      late http.Request seen;
      final client = MockClient((r) async {
        seen = r;
        return reply(jsonEncode(validJson()));
      });
      final e = await lookupWord(req, apiKey: 'sk-test', client: client);
      expect(e.translation, 'livre');
      expect(seen.url.toString(), 'https://api.anthropic.com/v1/messages');
      expect(seen.headers['x-api-key'], 'sk-test');
      final body = jsonDecode(seen.body) as Map;
      expect(body['model'], 'claude-haiku-5-5');
      expect((body['messages'] as List).first['content'], contains('كتاب'));
    });

    test('accepts JSON wrapped in prose', () async {
      final client = MockClient((_) async => reply('Voilà : ${jsonEncode(validJson())}'));
      expect((await lookupWord(req, apiKey: 'k', client: client)).term, 'كتاب');
    });

    test('retries once on server error then succeeds', () async {
      var calls = 0;
      final client = MockClient((_) async => ++calls == 1 ? http.Response('', 529) : reply(jsonEncode(validJson())));
      await lookupWord(req, apiKey: 'k', client: client);
      expect(calls, 2);
    });

    test('network failure throws kind=network after retry', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        throw http.ClientException('offline');
      });
      await expectLater(lookupWord(req, apiKey: 'k', client: client), lookupError(LookupErrorKind.network));
      expect(calls, 2);
    });

    test('rejected key is reported as auth and not retried', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('', 401);
      });
      await expectLater(lookupWord(req, apiKey: 'k', client: client), lookupError(LookupErrorKind.auth));
      expect(calls, 1);
    });

    test('invalid payload is not retried', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return reply('{"term":"x"}');
      });
      await expectLater(lookupWord(req, apiKey: 'k', client: client), lookupError(LookupErrorKind.invalid));
      expect(calls, 1);
    });
  });
}
