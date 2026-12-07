import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'migrations.dart';

Future<Database> openAppDatabase({String? path}) async {
  final dbPath = path ?? p.join(await getDatabasesPath(), 'omnilang.db');
  return openDatabase(
    dbPath,
    version: schemaVersion,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, version) => applyMigrations(db, 0, version),
    onUpgrade: (db, from, to) => applyMigrations(db, from, to),
  );
}
