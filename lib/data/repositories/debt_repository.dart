import 'dart:math';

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

  /// Deletes [ids] and every payment of theirs in **one transaction** — all of
  /// them or none (`BR-51`).
  ///
  /// Takes ids, never a condition. Which debts are "done" depends on their
  /// payments, so a `WHERE` over this table alone would be a second way of
  /// deciding it; the caller decides with `DebtCalc.isDone` and passes the result.
  ///
  /// Children first, explicitly, rather than trusting `ON DELETE CASCADE`: the
  /// cascade depends on `PRAGMA foreign_keys` being on for *this* connection,
  /// and `BackupRepository.restore` already chose not to bet a bulk delete on it.
  ///
  /// Chunked because SQLite caps bound variables (999 on older builds). Every
  /// chunk runs inside the same transaction, so a failure in the last one still
  /// rolls back the first.
  Future<void> deleteMany(Iterable<int> ids) async {
    final list = ids.toSet().toList();
    // `IN ()` is a syntax error, not a no-op.
    if (list.isEmpty) return;

    final db = await _db.database;
    await db.transaction((txn) async {
      for (var start = 0; start < list.length; start += _inChunk) {
        final part = list.sublist(start, min(start + _inChunk, list.length));
        final marks = List.filled(part.length, '?').join(', ');
        await txn.delete(
          'payments',
          where: 'debt_id IN ($marks)',
          whereArgs: part,
        );
        await txn.delete('debts', where: 'id IN ($marks)', whereArgs: part);
      }
    });
  }

  /// Ids per `IN (...)` — comfortably under SQLite's 999-variable floor.
  static const int _inChunk = 500;
}
