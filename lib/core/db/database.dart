import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'database.g.dart';

@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.file(File file) => AppDatabase(
    NativeDatabase.createInBackground(
      file,
      setup: (db) => db.execute('PRAGMA journal_mode = WAL'),
    ),
  );

  factory AppDatabase.memory() => AppDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        for (final name in ['title', 'author', 'added']) {
          await customStatement('DROP INDEX IF EXISTS item_by_$name');
        }
        await m.createIndex(itemByTitle);
        await m.createIndex(itemByAuthor);
        await m.createIndex(itemByAdded);
        await m.createIndex(itemByDuration);
      }
      if (from < 3) {
        // Descriptions stored with the details had lost their line breaks.
        await customStatement('UPDATE item SET detail_updated_at = NULL');
      }
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
