import '../db/app_database.dart';
import '../models/contact.dart';

/// CRUD over `contacts`. No Riverpod import, no derived values — balances are
/// [DebtCalc]'s job, not a SQL query's.
class ContactRepository {
  ContactRepository(this._db);

  final AppDatabase _db;

  Future<List<Contact>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('contacts', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Contact.fromMap).toList();
  }

  Future<Contact?> getById(int id) async {
    final db = await _db.database;
    final rows = await db.query(
      'contacts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Contact.fromMap(rows.first);
  }

  /// Duplicate names are allowed on purpose — two people really can both be
  /// "Anh Tuấn", and blocking that does more harm than good.
  Future<Contact> create({
    required String name,
    String? phone,
    String? note,
    required int colorIndex,
  }) async {
    final db = await _db.database;
    final createdAt = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert('contacts', {
      'name': name,
      'phone': phone,
      'note': note,
      'color_index': colorIndex,
      'created_at': createdAt,
    });
    return Contact(
      id: id,
      name: name,
      phone: phone,
      note: note,
      colorIndex: colorIndex,
      createdAt: createdAt,
    );
  }

  Future<void> update(Contact contact) async {
    final db = await _db.database;
    await db.update(
      'contacts',
      contact.toMap(),
      where: 'id = ?',
      whereArgs: [contact.id],
    );
  }

  /// Cascades to this contact's debts and their payments, via the foreign keys
  /// declared in [AppDatabase]. That only works because `PRAGMA foreign_keys`
  /// is enabled on open — without it this silently orphans rows that still
  /// count toward every total.
  Future<void> delete(int id) async {
    final db = await _db.database;
    await db.delete('contacts', where: 'id = ?', whereArgs: [id]);
  }
}
