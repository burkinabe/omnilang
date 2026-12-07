import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/data/app_database.dart';
import 'package:omnilang/data/word_repository.dart';
import 'package:omnilang/models/word.dart';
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

Future<WordRepository> openTestRepo({int Function()? now}) async => WordRepository(await openTestDb(), now: now);

LookupEntry entry([String term = 'كتاب']) => LookupEntry(
      term: term,
      translation: 'livre',
      transliteration: 'kitāb',
      context: 'Nom courant, registre neutre.',
      examples: const [Example('هذا كتاب', 'Ceci est un livre')],
    );
