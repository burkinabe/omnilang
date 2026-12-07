import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/data/app_database.dart';
import 'package:omnilang/data/migrations.dart';
import 'package:omnilang/data/word_repository.dart';
import 'package:omnilang/models/word.dart';
import 'package:omnilang/services/voice_notes.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _ffiReady = false;

/// Fresh in-memory database with the real migrations applied.
Future<Database> openTestDb() async {
  if (!_ffiReady) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    _ffiReady = true;
  }
  // Closing at teardown makes the next open a fresh in-memory database.
  final db = await openAppDatabase(path: inMemoryDatabasePath);
  addTearDown(db.close);
  return db;
}

/// A second, fully independent in-memory database (for tests that need two devices).
Future<WordRepository> openOtherTestRepo() async {
  await openTestDb(); // makes sure ffi is initialised
  final db = await databaseFactory.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      singleInstance: false,
      version: schemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, v) => applyMigrations(db, 0, v),
    ),
  );
  addTearDown(db.close);
  return WordRepository(db);
}

Future<WordRepository> openTestRepo({int Function()? now}) async => WordRepository(await openTestDb(), now: now);

LookupEntry entry([String term = 'كتاب']) => LookupEntry(
      term: term,
      translation: 'livre',
      transliteration: 'kitāb',
      context: 'Nom courant, registre neutre.',
      examples: const [Example('هذا كتاب', 'Ceci est un livre')],
    );

/// In-memory stand-in for the voice-notes directory.
class FakeFiles implements AudioFiles {
  final store = <String>{};
  @override
  Future<void> importRecording(String tempPath, String fileName) async => store.add(fileName);
  @override
  String pathFor(String fileName) => '/voice-notes/$fileName';
  @override
  Future<void> remove(String fileName) async => store.remove(fileName);
}
