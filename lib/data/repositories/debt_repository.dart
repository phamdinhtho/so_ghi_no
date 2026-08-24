import '../db/app_database.dart';
import '../models/debt.dart';
import '../models/debt_direction.dart';

/// CRUD over `debts`.
///
/// Note what is **not** here: no `getRemaining`, no `getOverdue`, no
/// `getTotalByDirection`. Those are derived values and live in
/// `utils/debt_calc.dart` — see `docs/adr/0001-debt-and-payment-tables.md`.
/// Putting them in SQL would give the app a second, silently diverging
/// implementation of every money rule.
class DebtRepository {
  DebtRepository(this._db);

  final AppDatabase _db;

  /// Newest first — the ledger reads top-down from the most recent event.
  Future<List<Debt>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('debts', orderBy: 'date DESC, created_at DESC');
    return rows.map(Debt.fromMap).toList();
  }

  Future<List<Debt>> getByContact(int contactId) async {
    final db = await _db.database;
    final rows = await db.query(
      'debts',
      where: 'contact_id = ?',
      whereArgs: [contactId],
      orderBy: 'date DESC, created_at DESC',
    );
    return rows.map(Debt.fromMap).toList();
  }

  Future<Debt?> getById(int id) async {
    final db = await _db.database;
    final rows = await db.query(
      'debts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Debt.fromMap(rows.first);
  }

  /// [principal] must be positive — the direction lives in [direction], never in
  /// the sign of the money. The DB enforces this too (`CHECK principal > 0`), so
  /// a caller that gets it wrong fails loudly instead of storing nonsense.
  Future<Debt> create({
    required int contactId,
    required DebtDirection direction,
    required int principal,
    required String date,
    String? dueDate,
    String? note,
  }) async {
    final db = await _db.database;
    final createdAt = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert('debts', {
      'contact_id': contactId,
      'direction': direction.storageValue,
      'principal': principal,
      'date': date,
      'due_date': dueDate,
      'note': note,
      'created_at': createdAt,
    });
    return Debt(
      id: id,
      contactId: contactId,
      direction: direction,
      principal: principal,
      date: date,
      dueDate: dueDate,
      note: note,
      createdAt: createdAt,
    );
  }

  Future<void> update(Debt debt) async {
    final db = await _db.database;
    await db.update(
      'debts',
      debt.toMap(),
      where: 'id = ?',
      whereArgs: [debt.id],
    );
  }

  /// Cascades to this debt's payments.
  Future<void> delete(int id) async {
    final db = await _db.database;
    await db.delete('debts', where: 'id = ?', whereArgs: [id]);
  }
}
