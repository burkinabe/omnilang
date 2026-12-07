import 'package:sqflite/sqflite.dart';

/// Each entry is one schema version (a list of statements). Appended by later phases.
const migrations = <List<String>>[
  [
    '''CREATE TABLE words (
       id INTEGER PRIMARY KEY AUTOINCREMENT,
       term TEXT NOT NULL,
       normalized_term TEXT NOT NULL,
       language TEXT NOT NULL,
       translation_language TEXT NOT NULL,
       translation TEXT NOT NULL,
       transliteration TEXT,
       context TEXT NOT NULL,
       examples TEXT NOT NULL,
       created_at INTEGER NOT NULL,
       last_reviewed_at INTEGER,
       ease REAL NOT NULL DEFAULT 2.5,
       interval INTEGER NOT NULL DEFAULT 0,
       due_at INTEGER,
       UNIQUE (language, normalized_term)
     )''',
    'CREATE INDEX idx_words_created ON words (created_at DESC)',
    'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
  ],
  // Phase 2: spaced review. Existing words become due immediately.
  [
    'UPDATE words SET due_at = created_at WHERE due_at IS NULL',
    'CREATE INDEX idx_words_due ON words (due_at)',
  ],
  // Phase 3: voice notes. `file` is a file name inside the app's voice-notes directory.
  [
    '''CREATE TABLE voice_notes (
       id INTEGER PRIMARY KEY AUTOINCREMENT,
       word_id INTEGER NOT NULL REFERENCES words(id) ON DELETE CASCADE,
       file TEXT NOT NULL,
       duration_ms INTEGER NOT NULL,
       created_at INTEGER NOT NULL
     )''',
    'CREATE INDEX idx_voice_notes_word ON voice_notes (word_id, created_at DESC)',
  ],
  // Phase 4: shadowing takes. example_index NULL = word voice note, integer = take for that example sentence.
  [
    'ALTER TABLE voice_notes ADD COLUMN example_index INTEGER',
    'CREATE INDEX idx_voice_notes_example ON voice_notes (word_id, example_index)',
  ],
  // Phase 5: review history for statistics and streaks.
  [
    '''CREATE TABLE review_log (
       id INTEGER PRIMARY KEY AUTOINCREMENT,
       word_id INTEGER NOT NULL REFERENCES words(id) ON DELETE CASCADE,
       grade TEXT NOT NULL,
       reviewed_at INTEGER NOT NULL
     )''',
    'CREATE INDEX idx_review_log_time ON review_log (reviewed_at)',
  ],
];

int get schemaVersion => migrations.length;

/// Applies migrations (from, to] inside the open transaction of onCreate/onUpgrade.
Future<void> applyMigrations(Database db, int from, int to) async {
  for (var v = from; v < to; v++) {
    for (final sql in migrations[v]) {
      await db.execute(sql);
    }
  }
}
