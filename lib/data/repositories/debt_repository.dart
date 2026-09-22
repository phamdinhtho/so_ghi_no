import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../models/debt.dart';
import '../models/debt_direction.dart';
import '../models/interest_terms.dart';

/// CRUD over `debts` — **and their `interest_terms`**.
///
/// The interest terms are a second table, but they have no life outside a debt,
/// and saving one without the other would leave a debt with the wrong rate
/// (`BF-DEBT-04` REQ-3). So they are read and written **here, in the same
/// transaction as the debt**. This is the one deliberate exception to "one
/// repository per table": a separate repository could not offer that atomicity
/// without leaking transactions into its callers.
///
/// Note what is **not** here: no `getRemaining`, no `getOverdue`, no
/// `getTotalByDirection`. Those are derived values and live in
/// `utils/debt_calc.dart` — see `docs/adr/0001-debt-and-payment-tables.md`.
/// Putting them in SQL would give the app a second, silently diverging
/// implementation of every money rule. The same goes for accrued interest: only
/// the *terms* are stored, never the interest (`BR-55`).
class DebtRepository {
  DebtRepository(this._db);

  final AppDatabase _db;

  /// Newest first — the ledger reads top-down from the most recent event.
  Future<List<Debt>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('debts', orderBy: 'date DESC, created_at DESC');
    return _withInterest(db, rows.map(Debt.fromMap).toList());
  }

  Future<List<Debt>> getByContact(int contactId) async {
    final db = await _db.database;
    final rows = await db.query(
      'debts',
      where: 'contact_id = ?',
      whereArgs: [contactId],
      orderBy: 'date DESC, created_at DESC',
    );
    return _withInterest(db, rows.map(Debt.fromMap).toList());
  }

  Future<Debt?> getById(int id) async {
    final db = await _db.database;
    final rows = await db.query(
      'debts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final found = await _withInterest(db, [Debt.fromMap(rows.first)]);
    return found.single;
  }

  /// Attaches each debt's terms. One extra query for the whole list rather than
  /// one per debt — and no per-debt work at all when nobody has interest, which
  /// is every debt that existed before v2.
  Future<List<Debt>> _withInterest(
    DatabaseExecutor db,
    List<Debt> debts,
  ) async {
    if (debts.isEmpty) return debts;
    final rows = await db.query('interest_terms');
    if (rows.isEmpty) return debts;
    final byDebt = {
      for (final row in rows) row['debt_id'] as int: InterestTerms.fromMap(row),
    };
    return [
      for (final debt in debts)
        byDebt[debt.id] == null
            ? debt
            : debt.copyWith(interest: byDebt[debt.id]),
    ];
  }

  /// [principal] must be positive — the direction lives in [direction], never in
  /// the sign of the money. The DB enforces this too (`CHECK principal > 0`), so
  /// a caller that gets it wrong fails loudly instead of storing nonsense.
  ///
  /// [interest] `null` means no interest (`BR-52`) and writes no row. When given,
  /// the debt and its terms are saved in **one transaction** — both or neither.
  Future<Debt> create({
    required int contactId,
    required DebtDirection direction,
    required int principal,
    required String date,
    String? dueDate,
    String? note,
    InterestTerms? interest,
  }) async {
    final db = await _db.database;
    final createdAt = DateTime.now().millisecondsSinceEpoch;
    final id = await db.transaction((txn) async {
      final debtId = await txn.insert('debts', {
        'contact_id': contactId,
        'direction': direction.storageValue,
        'principal': principal,
        'date': date,
        'due_date': dueDate,
        'note': note,
        'created_at': createdAt,
      });
      if (interest != null) {
        await txn.insert('interest_terms', {
          'debt_id': debtId,
          ...interest.toMap(),
          'created_at': createdAt,
        });
      }
      return debtId;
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
      interest: interest,
    );
  }

  /// Writes the debt **and** its interest in one transaction:
  /// `debt.interest == null` removes any terms (back to no interest), otherwise
  /// they are updated in place or inserted.
  Future<void> update(Debt debt) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.update(
        'debts',
        debt.toMap(),
        where: 'id = ?',
        whereArgs: [debt.id],
      );
      final interest = debt.interest;
      if (interest == null) {
        await txn.delete(
          'interest_terms',
          where: 'debt_id = ?',
          whereArgs: [debt.id],
        );
        return;
      }
      final changed = await txn.update(
        'interest_terms',
        interest.toMap(),
        where: 'debt_id = ?',
        whereArgs: [debt.id],
      );
      if (changed == 0) {
        await txn.insert('interest_terms', {
          'debt_id': debt.id,
          ...interest.toMap(),
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
    });
  }

  /// Cascades to this debt's payments; its interest terms are removed
  /// explicitly first, for the same reason [deleteMany] does not trust the
  /// cascade.
  Future<void> delete(int id) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete('interest_terms', where: 'debt_id = ?', whereArgs: [id]);
      await txn.delete('debts', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Deletes [ids] and every payment **and interest term** of theirs in **one
  /// transaction** — all of them or none (`BR-51`).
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
        await txn.delete(
          'interest_terms',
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
