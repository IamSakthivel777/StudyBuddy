import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

typedef ChildRow = ({
  String id,
  String name,
  int classLevel,
  Map<String, dynamic> data
});

/// SQLite database on this device. Each child has one row in `children`.
/// Nothing in here is ever sent anywhere.
class AppDatabase extends GeneratedDatabase {
  AppDatabase(super.executor);

  AppDatabase.onDevice()
      : super(driftDatabase(
          name: 'study_buddy',
          web: DriftWebOptions(
              sqlite3Wasm: Uri.parse('sqlite3.wasm'),
              driftWorker: Uri.parse('drift_worker.js')),
        ));

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(onCreate: (_) async {
        await customStatement('CREATE TABLE children ('
            'id TEXT NOT NULL PRIMARY KEY, '
            'name TEXT NOT NULL, '
            'class_level INTEGER NOT NULL, '
            'data TEXT NOT NULL, '
            'updated_at TEXT NOT NULL)');
        await customStatement('CREATE TABLE settings ('
            'key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)');
      });

  Future<List<ChildRow>> loadChildren() async {
    final rows = await customSelect('SELECT * FROM children ORDER BY id').get();
    return [
      for (final r in rows)
        (
          id: r.read<String>('id'),
          name: r.read<String>('name'),
          classLevel: r.read<int>('class_level'),
          data: jsonDecode(r.read<String>('data')) as Map<String, dynamic>,
        )
    ];
  }

  Future<void> saveChild(ChildRow c) => customStatement(
          'INSERT OR REPLACE INTO children '
          '(id, name, class_level, data, updated_at) VALUES (?, ?, ?, ?, ?)',
          [
            c.id,
            c.name,
            c.classLevel,
            jsonEncode(c.data),
            DateTime.now().toIso8601String(),
          ]);

  Future<void> deleteChild(String id) =>
      customStatement('DELETE FROM children WHERE id = ?', [id]);

  Future<Map<String, String>> loadSettings() async => {
        for (final r in await customSelect('SELECT * FROM settings').get())
          r.read<String>('key'): r.read<String>('value')
      };

  Future<void> saveSetting(String key, String value) => customStatement(
      'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
      [key, value]);

  Future<void> deleteEverything() => transaction(() async {
        await customStatement('DELETE FROM children');
        await customStatement('DELETE FROM settings');
      });
}
