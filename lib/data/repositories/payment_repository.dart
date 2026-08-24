import '../db/app_database.dart';
import '../models/payment.dart';

/// CRUD over `payments`.
class PaymentRepository {
  PaymentRepository(this._db);

  final AppDatabase _db;

  /// Every payment in the book.
  ///
  /// The whole table is loaded and kept in memory rather than queried per debt:
  /// at personal scale this is a few KB, and it lets [DebtCalc] compute any
  /// balance from one snapshot instead of firing an N+1 query per list row.
  Future<List<Payment>> getAll() async {
    final db = await _db.database;
    final rows = await db.query(
      'payments',
      orderBy: 'date DESC, created_at DESC',
    );
    return rows.map(Payment.fromMap).toList();
  }

  Future<List<Payment>> getByDebt(int debtId) async {
    final db = await _db.database;
    final rows = await db.query(
      'payments',
      where: 'debt_id = ?',
      whereArgs: [debtId],
      orderBy: 'date DESC, created_at DESC',
    );
    return rows.map(Payment.fromMap).toList();
  }

  /// [amount] must be positive. It **may** exceed the debt's remaining balance:
  /// overpayment is a real thing users do (rounding up, interest settled off the
  /// books) and the domain allows it — see `docs/domain_model.md` rule 1. The UI
  /// warns; neither this method nor the DB blocks it.
  Future<Payment> create({
    required int debtId,
    required int amount,
    required String date,
    String? note,
  }) async {
    final db = await _db.database;
    final createdAt = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert('payments', {
      'debt_id': debtId,
      'amount': amount,
      'date': date,
      'note': note,
      'created_at': createdAt,
    });
    return Payment(
      id: id,
      debtId: debtId,
      amount: amount,
      date: date,
      note: note,
      createdAt: createdAt,
    );
  }

  Future<void> update(Payment payment) async {
    final db = await _db.database;
    await db.update(
      'payments',
      payment.toMap(),
      where: 'id = ?',
      whereArgs: [payment.id],
    );
  }

  /// Deleting a payment changes a balance, so callers must confirm first — see
  /// the design skill's "Destructive actions".
  Future<void> delete(int id) async {
    final db = await _db.database;
    await db.delete('payments', where: 'id = ?', whereArgs: [id]);
  }
}
