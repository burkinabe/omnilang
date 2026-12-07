import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/languages.dart';
import '../models/word.dart';

enum LookupErrorKind { network, server, invalid, auth }

class LookupException implements Exception {
  LookupException(this.message, this.kind);
  final String message;
  final LookupErrorKind kind;
  @override
  String toString() => message;
}

class LookupRequest {
  const LookupRequest({required this.term, required this.language, required this.translationLanguage});
  final String term;
  final String language;
  final String translationLanguage;
}

const apiUrl = 'https://api.anthropic.com/v1/messages';
const defaultModel = 'claude-haiku-5-5';

bool _str(Object? v) => v is String && v.trim().isNotEmpty;

/// Validates the untrusted JSON returned by the model. Throws LookupException(invalid).
LookupEntry validateEntry(Object? data) {
  if (data is! Map) throw LookupException('Réponse invalide', LookupErrorKind.invalid);
  if (!_str(data['term']) || !_str(data['translation']) || !_str(data['context'])) {
    throw LookupException('Réponse incomplète (terme, traduction ou contexte manquant)', LookupErrorKind.invalid);
  }
  final ex = data['examples'];
  if (ex is! List || ex.isEmpty) {
    throw LookupException('Aucun exemple dans la réponse', LookupErrorKind.invalid);
  }
  final examples = ex.take(5).map((e) {
    if (e is! Map || !_str(e['text']) || !_str(e['translation'])) {
      throw LookupException('Exemple invalide', LookupErrorKind.invalid);
    }
    return Example((e['text'] as String).trim(), (e['translation'] as String).trim());
  }).toList();
  final translit = data['transliteration'];
  return LookupEntry(
    term: (data['term'] as String).trim(),
    translation: (data['translation'] as String).trim(),
    transliteration: _str(translit) ? (translit as String).trim() : null,
    context: (data['context'] as String).trim(),
    examples: examples,
  );
}

String buildPrompt(LookupRequest r) {
  final target = languageByCode(r.language).name.toLowerCase();
  final tr = languageByCode(r.translationLanguage).name.toLowerCase();
  return 'Tu es un dictionnaire pour apprenants. Mot ou expression en $target : ${jsonEncode(r.term)}.\n'
      'Réponds UNIQUEMENT par un objet JSON (sans markdown) de la forme :\n'
      '{"term": forme canonique du mot en $target (avec voyelles/diacritiques utiles),\n'
      ' "translation": traduction en $tr,\n'
      ' "transliteration": translittération latine, ou null si l\'écriture est déjà latine,\n'
      ' "context": 1 à 2 phrases en $tr sur le contexte d\'emploi (registre, nuances, quand l\'utiliser),\n'
      ' "examples": [2 ou 3 objets {"text": phrase en $target, "translation": traduction en $tr}]}';
}

/// Extracts the JSON object from the model's text reply.
Object? extractJson(String text) {
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start < 0 || end <= start) throw LookupException('Réponse illisible', LookupErrorKind.invalid);
  try {
    return jsonDecode(text.substring(start, end + 1));
  } on FormatException {
    throw LookupException('Réponse illisible', LookupErrorKind.invalid);
  }
}

Future<LookupEntry> _attempt(LookupRequest req, http.Client client, String apiKey, String model, Duration timeout) async {
  http.Response res;
  try {
    res = await client
        .post(
          Uri.parse(apiUrl),
          headers: {
            'x-api-key': apiKey,
            'anthropic-version': '2023-06-01',
            'content-type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'max_tokens': 800,
            'messages': [
              {'role': 'user', 'content': buildPrompt(req)},
            ],
          }),
        )
        .timeout(timeout);
  } on Exception {
    throw LookupException('Impossible de joindre le service (connexion ou délai dépassé)', LookupErrorKind.network);
  }
  if (res.statusCode == 401 || res.statusCode == 403) {
    throw LookupException('Clé API refusée : vérifie-la dans les Réglages.', LookupErrorKind.auth);
  }
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw LookupException('Erreur du service (${res.statusCode})', LookupErrorKind.server);
  }
  Object? body;
  try {
    body = jsonDecode(utf8.decode(res.bodyBytes));
  } on FormatException {
    throw LookupException('Réponse illisible', LookupErrorKind.invalid);
  }
  var text = '';
  if (body is Map && body['content'] is List) {
    for (final b in body['content'] as List) {
      if (b is Map && b['type'] == 'text' && b['text'] is String) {
        text = b['text'] as String;
        break;
      }
    }
  }
  return validateEntry(extractJson(text));
}

/// Calls the Claude API directly; retries on network/server errors only.
Future<LookupEntry> lookupWord(
  LookupRequest req, {
  required String apiKey,
  http.Client? client,
  String model = defaultModel,
  Duration timeout = const Duration(seconds: 30),
  int retries = 1,
}) async {
  final c = client ?? http.Client();
  LookupException? last;
  for (var i = 0; i <= retries; i++) {
    try {
      return await _attempt(req, c, apiKey, model, timeout);
    } on LookupException catch (e) {
      last = e;
      if (e.kind == LookupErrorKind.invalid || e.kind == LookupErrorKind.auth) break;
    }
  }
  throw last!;
}
