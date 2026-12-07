import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../core/sm2.dart';
import '../models/word.dart';
import '../core/stats.dart';
import '../services/backup.dart';
import '../services/reminders.dart';

VoiceNote _toVoiceNote(Map<String, Object?> r) => VoiceNote(
      id: r['id'] as int,
      wordId: r['word_id'] as int,
      file: r['file'] as String,
      durationMs: r['duration_ms'] as int,
      createdAt: r['created_at'] as int,
      exampleIndex: r['example_index'] as int?,
    );

Word _toWord(Map<String, Object?> r) => Word(
      id: r['id'] as int,
      term: r['term'] as String,
      normalizedTerm: r['normalized_term'] as String,
      language: r['language'] as String,
      translationLanguage: r['translation_language'] as String,
      translation: r['translation'] as String,
      transliteration: r['transliteration'] as String?,
      context: r['context'] as String,
      examples: [
        for (final e in jsonDecode(r['examples'] as String) as List)
          Example((e as Map)['text'] as String, e['translation'] as String),
      ],
      createdAt: r['created_at'] as int,
      ease: (r['ease'] as num).toDouble(),
      interval: r['interval'] as int,
      dueAt: r['due_at'] as int?,
      lastReviewedAt: r['last_reviewed_at'] as int?,
    );

class WordRepository {
  WordRepository(this.db, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);
  final Database db;
  final int Function() _now;

  Future<Word> create(LookupEntry e,
      {required String normalizedTerm, required String language, required String translationLanguage}) async {
    final now = _now();
    final id = await db.insert('words', {
      'term': e.term,
      'normalized_term': normalizedTerm,
      'language': language,
      'translation_language': translationLanguage,
      'translation': e.translation,
      'transliteration': e.transliteration,
      'context': e.context,
      'examples': jsonEncode([for (final x in e.examples) x.toJson()]),
      'created_at': now,
      'due_at': now,
    });
    return (await getById(id))!;
  }

  Future<Word?> getById(int id) async {
    final rows = await db.query('words', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _toWord(rows.first);
  }

  Future<Word?> findByNormalizedTerm(String language, String normalizedTerm) async {
    final rows = await db.query('words',
        where: 'language = ? AND normalized_term = ?', whereArgs: [language, normalizedTerm]);
    return rows.isEmpty ? null : _toWord(rows.first);
  }

  /// Newest first; optional text filter on term, normalized term or translation.
  Future<List<Word>> list([String query = '']) async {
    final q = query.trim();
    if (q.isEmpty) {
      return (await db.query('words', orderBy: 'created_at DESC, id DESC')).map(_toWord).toList();
    }
    final like = '%${q.toLowerCase().replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}')}%';
    final rows = await db.query(
      'words',
      where: "lower(term) LIKE ? ESCAPE '\\' OR normalized_term LIKE ? ESCAPE '\\' OR lower(translation) LIKE ? ESCAPE '\\'",
      whereArgs: [like, like, like],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(_toWord).toList();
  }

  Future<List<Word>> listByLanguage(String language) async =>
      (await db.query('words', where: 'language = ?', whereArgs: [language], orderBy: 'id ASC')).map(_toWord).toList();

  /// Deletes the word and its voice note rows (files are removed by the voice notes service).
  Future<void> delete(int id) async {
    await db.delete('voice_notes', where: 'word_id = ?', whereArgs: [id]);
    await db.delete('words', where: 'id = ?', whereArgs: [id]);
  }

  Future<Settings> getSettings() async {
    final rows = await db.query('settings');
    final m = {for (final r in rows) r['key'] as String: r['value'] as String};
    return Settings(
      targetLanguage: m['targetLanguage'] ?? 'ar',
      translationLanguage: m['translationLanguage'] ?? 'fr',
    );
  }

  Future<void> saveSettings(Settings s) async {
    final batch = db.batch();
    for (final e in {'targetLanguage': s.targetLanguage, 'translationLanguage': s.translationLanguage}.entries) {
      batch.insert('settings', {'key': e.key, 'value': e.value}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  /// Number of words due at or before [ts].
  Future<int> countDueBy(int ts) async {
    final r = await db.rawQuery('SELECT COUNT(*) AS n FROM words WHERE due_at <= ?', [ts]);
    return r.first['n'] as int;
  }

  Future<int> countDueNow() => countDueBy(_now());

  /// Most overdue first.
  Future<List<Word>> listDue(int now, int limit) async => (await db.query('words',
          where: 'due_at <= ?', whereArgs: [now], orderBy: 'due_at ASC, id ASC', limit: limit))
      .map(_toWord)
      .toList();

  Future<Word> recordReview(int id, Grade grade, [int? at]) async {
    final now = at ?? _now();
    final w = await getById(id);
    if (w == null) throw StateError('Mot introuvable');
    final next = schedule(SrsState(w.ease, w.interval), grade, now);
    await db.update(
      'words',
      {'ease': next.ease, 'interval': next.interval, 'due_at': next.dueAt, 'last_reviewed_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
    await db.insert('review_log', {'word_id': id, 'grade': grade.name, 'reviewed_at': now});
    return (await getById(id))!;
  }

  Future<ReminderSettings> getReminderSettings() async {
    final rows = await db.query('settings');
    final m = {for (final r in rows) r['key'] as String: r['value'] as String};
    return ReminderSettings(
      enabled: m['reminderEnabled'] == '1',
      hour: int.tryParse(m['reminderHour'] ?? '') ?? 19,
      minute: int.tryParse(m['reminderMinute'] ?? '') ?? 0,
    );
  }

  Future<void> saveReminderSettings(ReminderSettings s) async {
    final batch = db.batch();
    for (final e in {
      'reminderEnabled': s.enabled ? '1' : '0',
      'reminderHour': '${s.hour}',
      'reminderMinute': '${s.minute}',
    }.entries) {
      batch.insert('settings', {'key': e.key, 'value': e.value}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<VoiceNote> addVoiceNote({
    required int wordId,
    required String file,
    required int durationMs,
    int? exampleIndex,
  }) async {
    final id = await db.insert('voice_notes', {
      'word_id': wordId,
      'file': file,
      'duration_ms': durationMs,
      'created_at': _now(),
      'example_index': exampleIndex,
    });
    return (await getVoiceNote(id))!;
  }

  /// Word voice notes only (not shadowing takes), newest first.
  Future<List<VoiceNote>> listVoiceNotes(int wordId) async => (await db.query('voice_notes',
          where: 'word_id = ? AND example_index IS NULL', whereArgs: [wordId], orderBy: 'created_at DESC, id DESC'))
      .map(_toVoiceNote)
      .toList();

  /// Shadowing takes for one example sentence, newest first.
  Future<List<VoiceNote>> listShadowTakes(int wordId, int exampleIndex) async => (await db.query('voice_notes',
          where: 'word_id = ? AND example_index = ?',
          whereArgs: [wordId, exampleIndex],
          orderBy: 'created_at DESC, id DESC'))
      .map(_toVoiceNote)
      .toList();

  /// All example sentences of the words in [language], newest word first, with their take counts.
  Future<List<ShadowSentence>> listShadowSentences(String language, [String query = '']) async {
    final words = (await db.query('words', where: 'language = ?', whereArgs: [language], orderBy: 'created_at DESC, id DESC'))
        .map(_toWord)
        .toList();
    final counts = await db.rawQuery(
      'SELECT v.word_id AS w, v.example_index AS i, COUNT(*) AS n FROM voice_notes v '
      'JOIN words x ON x.id = v.word_id WHERE x.language = ? AND v.example_index IS NOT NULL '
      'GROUP BY v.word_id, v.example_index',
      [language],
    );
    final byKey = {for (final c in counts) '${c['w']}:${c['i']}': c['n'] as int};
    final q = query.trim().toLowerCase();
    final out = <ShadowSentence>[];
    for (final w in words) {
      for (var i = 0; i < w.examples.length; i++) {
        final e = w.examples[i];
        if (q.isNotEmpty && !'${e.text} ${e.translation} ${w.term}'.toLowerCase().contains(q)) continue;
        out.add(ShadowSentence(
          wordId: w.id,
          exampleIndex: i,
          term: w.term,
          language: w.language,
          text: e.text,
          translation: e.translation,
          takes: byKey['${w.id}:$i'] ?? 0,
        ));
      }
    }
    return out;
  }

  Future<VoiceNote?> getVoiceNote(int id) async {
    final rows = await db.query('voice_notes', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _toVoiceNote(rows.first);
  }

  Future<void> deleteVoiceNote(int id) => db.delete('voice_notes', where: 'id = ?', whereArgs: [id]).then((_) {});

  /// Every voice file of a word; used when deleting the word.
  Future<List<String>> listAllVoiceFiles(int wordId) async => [
        for (final r in await db.query('voice_notes', columns: ['file'], where: 'word_id = ?', whereArgs: [wordId]))
          r['file'] as String,
      ];

  Future<Stats> getStats([DateTime? now]) async {
    final intervals = [for (final r in await db.query('words', columns: ['interval'])) r['interval'] as int];
    final reviews = [
      for (final r in await db.query('review_log', columns: ['reviewed_at', 'grade']))
        ReviewEntry(r['reviewed_at'] as int, Grade.values.byName(r['grade'] as String)),
    ];
    return computeStats(intervals, reviews, now ?? DateTime.fromMillisecondsSinceEpoch(_now()));
  }

  Future<List<BackupWord>> exportWords() async {
    final words = (await db.query('words', orderBy: 'id ASC')).map(_toWord).toList();
    final logs = await db.query('review_log', orderBy: 'reviewed_at ASC, id ASC');
    return [
      for (final w in words)
        BackupWord(
          term: w.term,
          language: w.language,
          translationLanguage: w.translationLanguage,
          translation: w.translation,
          transliteration: w.transliteration,
          context: w.context,
          examples: w.examples,
          createdAt: w.createdAt,
          ease: w.ease,
          interval: w.interval,
          dueAt: w.dueAt,
          lastReviewedAt: w.lastReviewedAt,
          reviews: [
            for (final l in logs)
              if (l['word_id'] == w.id) BackupReview(Grade.values.byName(l['grade'] as String), l['reviewed_at'] as int),
          ],
        ),
    ];
  }

  /// All-or-nothing merge; words already present (language + normalized term) are skipped.
  Future<ImportResult> importWords(List<(BackupWord, String)> words) {
    return db.transaction((txn) async {
      var added = 0;
      var skipped = 0;
      for (final (w, normalized) in words) {
        final existing = await txn.query('words',
            columns: ['id'], where: 'language = ? AND normalized_term = ?', whereArgs: [w.language, normalized]);
        if (existing.isNotEmpty) {
          skipped++;
          continue;
        }
        final id = await txn.insert('words', {
          'term': w.term,
          'normalized_term': normalized,
          'language': w.language,
          'translation_language': w.translationLanguage,
          'translation': w.translation,
          'transliteration': w.transliteration,
          'context': w.context,
          'examples': jsonEncode([for (final e in w.examples) e.toJson()]),
          'created_at': w.createdAt,
          'last_reviewed_at': w.lastReviewedAt,
          'ease': w.ease,
          'interval': w.interval,
          'due_at': w.dueAt,
        });
        for (final r in w.reviews) {
          await txn.insert('review_log', {'word_id': id, 'grade': r.grade.name, 'reviewed_at': r.reviewedAt});
        }
        added++;
      }
      return ImportResult(added, skipped);
    });
  }
}
