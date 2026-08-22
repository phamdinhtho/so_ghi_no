import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import '../db/app_database.dart';
import '../models/app_settings.dart';

/// The `settings` key/value table, read and written as one [AppSettings] object.
///
/// A key/value table rather than a one-row table with N columns: adding a
/// setting later then needs no schema migration at all.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<AppSettings> load() async {
    final db = await _db.database;
    final rows = await db.query('settings');
    final map = <String, String?>{
      for (final row in rows) row['key'] as String: row['value'] as String?,
    };
    return AppSettings.fromRows(map);
  }

  /// Writes every key in one transaction, so a crash mid-save can't leave the
  /// app with half of the previous settings and half of the new ones.
  Future<void> save(AppSettings settings) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      for (final entry in settings.toRows().entries) {
        await txn.insert('settings', {
          'key': entry.key,
          'value': entry.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
