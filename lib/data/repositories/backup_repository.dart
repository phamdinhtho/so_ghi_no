import '../backup/backup_codec.dart';
import '../db/app_database.dart';
import '../models/app_settings.dart';

/// Replaces the whole book with the contents of a backup file (`BF-EXP-02`).
///
/// The only write path in this project that touches four tables at once, and the
/// only one that **deletes data the user did not individually choose to delete**.
/// Everything about it is shaped by `BR-32`: one transaction, all of it or none
/// of it.
///
/// There is deliberately **no export method here**. Export reads the same lists
/// the screens already watch, so routing it through a second read path would
/// create a second way to answer "what is in the book" — and the two could
/// disagree. Writing needs raw SQL and a transaction; reading does not.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  /// Wipes the book and writes [data] in its place, in one transaction.
  ///
  /// `BR-30` — replace, never merge. `BR-06` allows two contacts to share a
  /// name, so "is this row the same person as that one" has no answer, and the
  /// merge branches are both worse than replacing: duplicate everybody, or
  /// silently fuse two people and **add their debts together**.
  ///
  /// `BR-32` / `EC-11` — a failure anywhere inside rolls the whole thing back.
  /// The user ends up with either their old book intact or the new one complete;
  /// there is no third state, because a half-restored ledger is one nobody can
  /// unpick.
  Future<void> restore(BackupData data) async {
    final db = await _db.database;

    await db.transaction((txn) async {
      // Children first. `ON DELETE CASCADE` would handle it, but relying on that
      // here means relying on `PRAGMA foreign_keys` being on for *this*
      // connection — and the pragma is per-connection. Deleting in dependency
      // order is correct either way.
      await txn.delete('payments');
      await txn.delete('interest_terms');
      await txn.delete('debts');
      await txn.delete('contacts');
      await txn.delete('settings');

      // Ids are written explicitly rather than left to AUTOINCREMENT. They are
      // what ties a payment to its debt and a debt to its contact; letting
      // SQLite assign new ones would keep every row and lose every relationship.
      for (final contact in data.contacts) {
        await txn.insert('contacts', {
          'id': contact.id,
          'name': contact.name,
          'phone': contact.phone,
          'note': contact.note,
          'color_index': contact.colorIndex,
          'created_at': contact.createdAt,
        });
      }

      for (final debt in data.debts) {
        await txn.insert('debts', {
          'id': debt.id,
          'contact_id': debt.contactId,
          'direction': debt.direction.name,
          'principal': debt.principal,
          'date': debt.date,
          'due_date': debt.dueDate,
          'note': debt.note,
          'created_at': debt.createdAt,
        });
        final interest = debt.interest;
        if (interest != null) {
          await txn.insert('interest_terms', {
            'debt_id': debt.id,
            ...interest.toMap(),
            'created_at': debt.createdAt,
          });
        }
      }

      for (final payment in data.payments) {
        await txn.insert('payments', {
          'id': payment.id,
          'debt_id': payment.debtId,
          'amount': payment.amount,
          'date': payment.date,
          'note': payment.note,
          'created_at': payment.createdAt,
        });
      }

      // `AC-EXP-02-12` — settings follow the file, including the payee account.
      // `AppSettings.toRows` writes empty strings for an absent account rather
      // than omitting the keys, which is what makes "the file had no account"
      // actually clear one that is already there.
      for (final entry in data.settings.toRows().entries) {
        await txn.insert('settings', {'key': entry.key, 'value': entry.value});
      }
    });
  }

  /// How many rows the book holds right now.
  ///
  /// Feeds the "this is what you are about to lose" line of `BR-31`. Counted in
  /// SQL rather than read from the caches on purpose: this figure is the last
  /// thing a user sees before an irreversible delete, so it comes from the
  /// database itself, not from whatever a provider happens to be holding.
  ///
  /// Counting rows is not money arithmetic, so it does not belong to
  /// `debt_calc.dart` (project rule 2).
  Future<BookCounts> counts() async {
    final db = await _db.database;

    Future<int> count(String table) async {
      final rows = await db.rawQuery('SELECT COUNT(*) AS n FROM $table');
      return rows.first['n'] as int? ?? 0;
    }

    return (
      contacts: await count('contacts'),
      debts: await count('debts'),
      payments: await count('payments'),
    );
  }
}

/// Row counts for one book. Used for both sides of an import confirmation: what
/// is coming in, and what is going away.
typedef BookCounts = ({int contacts, int debts, int payments});

/// True when there is nothing to lose — `AF-01` skips the destructive warning.
bool isEmptyBook(BookCounts counts) =>
    counts.contacts == 0 && counts.debts == 0 && counts.payments == 0;

/// Counts of what a decoded file would put into the book.
BookCounts countsOf(BackupData data) => (
  contacts: data.contacts.length,
  debts: data.debts.length,
  payments: data.payments.length,
);

/// Whether [settings] carries a usable payee account, for the import summary.
bool hasPayee(AppSettings settings) => settings.payee?.isUsable ?? false;
