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
  static const _version = 1;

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
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // v1 is the initial schema — nothing to migrate from yet. Every future
    // `_version` bump adds an `if (oldVersion < n)` block here.
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
