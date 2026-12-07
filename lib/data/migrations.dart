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
