import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// The one and only source of truth for this app's data. No network layer
/// exists — see `docs/adr/0003-offline-only.md`.
///
/// Opening is lazy and memoised: the first caller to await [database] triggers
/// the open, everyone after gets the same handle.
class AppDatabase {
  AppDatabase({String? path}) : _pathOverride = path;

  /// Overridden in tests to point at an in-memory database.
  final String? _pathOverride;

  static const _fileName = 'so_ghi_no.db';

  /// Bump this **and** add an `onUpgrade` branch in the same change. A schema
  /// change with no upgrade path works on a fresh install and crashes every
  /// existing one — which is exactly the bug you can't see while developing.
  static const _version = 3;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = _pathOverride ?? p.join(await getDatabasesPath(), _fileName);
    return openDatabase(
      path,
      version: _version,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// sqflite does **not** enable foreign keys by default, and it's per
  /// connection, not per database. Without this the `ON DELETE CASCADE` clauses
  /// below are decorative: deleting a contact would leave orphaned debts and
  /// payments that still count toward every total.
  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE contacts (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        name        TEXT    NOT NULL,
        phone       TEXT,
        note        TEXT,
        color_index INTEGER NOT NULL DEFAULT 0,
        created_at  INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE debts (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        contact_id INTEGER NOT NULL REFERENCES contacts(id) ON DELETE CASCADE,
        direction  TEXT    NOT NULL CHECK (direction IN ('lend', 'borrow')),
        principal  INTEGER NOT NULL CHECK (principal > 0),
        date       TEXT    NOT NULL,
        due_date   TEXT,
        note       TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_debts_contact ON debts(contact_id)');
    await db.execute('CREATE INDEX idx_debts_due_date ON debts(due_date)');

    await db.execute('''
      CREATE TABLE payments (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        debt_id    INTEGER NOT NULL REFERENCES debts(id) ON DELETE CASCADE,
        amount     INTEGER NOT NULL CHECK (amount > 0),
        date       TEXT    NOT NULL,
        note       TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_payments_debt ON payments(debt_id)');

    await db.execute('''
      CREATE TABLE settings (
        key   TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    await _createInterestTerms(db);
    await _addAdvancedInterest(db);
  }

  /// v2 — interest (`BF-DEBT-04`, `docs/adr/0005-interest-model.md`).
  ///
  /// A **separate table**, not a column on `debts`: a debt with no row here has
  /// no interest and behaves exactly as it did in v1, so no existing data needs
  /// migrating. `debt_id` being the primary key is what makes "0..1 per debt" a
  /// fact the database enforces rather than one the code has to remember.
  ///
  /// Shared by [_onCreate] and [_onUpgrade] so a fresh install and an upgraded
  /// one cannot end up with different tables.
  static Future<void> _createInterestTerms(Database db) async {
    await db.execute('''
      CREATE TABLE interest_terms (
        debt_id     INTEGER PRIMARY KEY REFERENCES debts(id) ON DELETE CASCADE,
        rate_ppm    INTEGER NOT NULL CHECK (rate_ppm > 0),
        rate_unit   TEXT    NOT NULL CHECK (rate_unit IN ('month', 'year')),
        method      TEXT    NOT NULL CHECK (method IN ('declining', 'fixed')),
        term_months INTEGER NOT NULL CHECK (term_months >= 1),
        created_at  INTEGER NOT NULL
      )
    ''');
  }

  /// v3 — the advanced tier of interest (`BF-DEBT-04` `BR-59`, `BR-65`, `BR-66`).
  ///
  /// Four columns **added** to `interest_terms`, each defaulting to what a v2 row
  /// already means — no compounding, interest from the day the debt arose, no
  /// separate overdue rate — so a debt that never opens the advanced screen is
  /// byte-for-byte the debt it was. Nothing is rebuilt and no row is rewritten.
  ///
  /// Only per-column `CHECK`s here: SQLite's `ADD COLUMN` cannot add one that spans
  /// columns. "Compound needs declining" and "an overdue rate needs interest from
  /// the debt's date" are asserted where `InterestTerms` is built instead.
  ///
  /// Called by **both** [_onCreate] and [_onUpgrade], so a fresh install and an
  /// upgraded one end up with the same table by construction, not by discipline.
  static Future<void> _addAdvancedInterest(Database db) async {
    await db.execute(
      'ALTER TABLE interest_terms ADD COLUMN compound INTEGER NOT NULL '
      'DEFAULT 0 CHECK (compound IN (0, 1))',
    );
    await db.execute(
      'ALTER TABLE interest_terms ADD COLUMN starts_from TEXT NOT NULL '
      "DEFAULT 'date' CHECK (starts_from IN ('date', 'due_date'))",
    );
    await db.execute(
      'ALTER TABLE interest_terms ADD COLUMN overdue_rate_ppm INTEGER '
      'CHECK (overdue_rate_ppm IS NULL OR overdue_rate_ppm > 0)',
    );
    await db.execute(
      'ALTER TABLE interest_terms ADD COLUMN overdue_rate_unit TEXT '
      "CHECK (overdue_rate_unit IS NULL OR overdue_rate_unit IN ('month', 'year'))",
    );
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Every `_version` bump adds an `if (oldVersion < n)` block here — and the
    // matching change in `_onCreate`, or a fresh install diverges from an
    // upgraded one.
    if (oldVersion < 2) {
      await _createInterestTerms(db);
    }
    if (oldVersion < 3) {
      await _addAdvancedInterest(db);
    }
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
