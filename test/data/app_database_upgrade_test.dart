import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Rule 6: a schema change with no `onUpgrade` branch works on a fresh install
/// and crashes every phone that already has the app — the bug you cannot see
/// while developing. So this builds a real **v1** file, fills it, and reopens it
/// with the current code.
///
/// The v1 DDL below is a frozen copy on purpose. Reading it from `AppDatabase`
/// would make the test follow the schema it is meant to check the upgrade *from*.
void main() {
  late Directory dir;
  late String path;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('so_ghi_no_upgrade_');
    path = '${dir.path}/so_ghi_no.db';
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  Future<void> buildV1() async {
    final v1 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE contacts (
              id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
              phone TEXT, note TEXT, color_index INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL)''');
          await db.execute('''
            CREATE TABLE debts (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              contact_id INTEGER NOT NULL REFERENCES contacts(id) ON DELETE CASCADE,
              direction TEXT NOT NULL CHECK (direction IN ('lend', 'borrow')),
              principal INTEGER NOT NULL CHECK (principal > 0),
              date TEXT NOT NULL, due_date TEXT, note TEXT,
              created_at INTEGER NOT NULL)''');
          await db.execute('''
            CREATE TABLE payments (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              debt_id INTEGER NOT NULL REFERENCES debts(id) ON DELETE CASCADE,
              amount INTEGER NOT NULL CHECK (amount > 0),
              date TEXT NOT NULL, note TEXT, created_at INTEGER NOT NULL)''');
          await db.execute(
            'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
          );
        },
      ),
    );
    await v1.insert('contacts', {'name': 'An', 'created_at': 1});
    await v1.insert('debts', {
      'contact_id': 1,
      'direction': 'lend',
      'principal': 1000000,
      'date': '2026-01-01',
      'created_at': 2,
    });
    await v1.insert('payments', {
      'debt_id': 1,
      'amount': 300000,
      'date': '2026-02-01',
      'created_at': 3,
    });
    await v1.close();
  }

  test('nâng cấp v1 → v3 giữ nguyên dữ liệu và thêm interest_terms', () async {
    await buildV1();

    final upgraded = await AppDatabase(path: path).database;

    expect(await upgraded.getVersion(), 3);
    expect(await upgraded.query('contacts'), hasLength(1));
    final debts = await upgraded.query('debts');
    expect(debts.single['principal'], 1000000);
    expect(await upgraded.query('payments'), hasLength(1));
    // Không có dòng nào = không lãi: mọi khoản cũ giữ hành vi cũ (BR-52).
    expect(await upgraded.query('interest_terms'), isEmpty);
    await upgraded.close();
  });

  test('sau nâng cấp bảng mới dùng được và ép đúng ràng buộc', () async {
    await buildV1();
    final db = await AppDatabase(path: path).database;

    await db.insert('interest_terms', {
      'debt_id': 1,
      'rate_ppm': 27800,
      'rate_unit': 'month',
      'method': 'declining',
      'term_months': 12,
      'created_at': 10,
    });
    expect(await db.query('interest_terms'), hasLength(1));

    // "0..1 lãi cho mỗi khoản" do DB ép (debt_id là khoá chính).
    expect(
      () => db.insert('interest_terms', {
        'debt_id': 1,
        'rate_ppm': 1,
        'rate_unit': 'year',
        'method': 'fixed',
        'term_months': 1,
        'created_at': 11,
      }),
      throwsA(isA<DatabaseException>()),
    );
    // Lãi 0 không tồn tại: 0% = vắng mặt một dòng, không phải một dòng = 0.
    expect(
      () => db.insert('interest_terms', {
        'debt_id': 1,
        'rate_ppm': 0,
        'rate_unit': 'year',
        'method': 'fixed',
        'term_months': 1,
        'created_at': 12,
      }),
      throwsA(isA<DatabaseException>()),
    );
    await db.close();
  });

  test('xoá khoản thì điều khoản lãi đi theo (ON DELETE CASCADE)', () async {
    await buildV1();
    final db = await AppDatabase(path: path).database;
    await db.insert('interest_terms', {
      'debt_id': 1,
      'rate_ppm': 27800,
      'rate_unit': 'month',
      'method': 'fixed',
      'term_months': 6,
      'created_at': 10,
    });

    await db.delete('debts', where: 'id = 1');

    expect(await db.query('interest_terms'), isEmpty);
    await db.close();
  });

  test(
    'cài mới có bảng interest_terms ngay từ đầu (khớp bản nâng cấp)',
    () async {
      final db = await AppDatabase(path: '${dir.path}/fresh.db').database;

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'interest_terms'",
      );
      expect(tables, hasLength(1));
      await db.close();
    },
  );

  group('v2 → v3 — tuỳ chọn nâng cao của lãi (BF-DEBT-04 REQ-9)', () {
    /// Một DB **v2 thật**: đúng bảng `interest_terms` như bản đã cài trên máy tester,
    /// chưa có bốn cột nâng cao. Bản sao đóng băng — đọc từ `AppDatabase` thì test sẽ
    /// đi theo chính cái schema mà nó phải kiểm là nâng cấp TỪ đâu.
    Future<void> buildV2() async {
      final v2 = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE contacts (
                id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
                phone TEXT, note TEXT, color_index INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL)''');
            await db.execute('''
              CREATE TABLE debts (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                contact_id INTEGER NOT NULL REFERENCES contacts(id) ON DELETE CASCADE,
                direction TEXT NOT NULL CHECK (direction IN ('lend', 'borrow')),
                principal INTEGER NOT NULL CHECK (principal > 0),
                date TEXT NOT NULL, due_date TEXT, note TEXT,
                created_at INTEGER NOT NULL)''');
            await db.execute('''
              CREATE TABLE payments (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                debt_id INTEGER NOT NULL REFERENCES debts(id) ON DELETE CASCADE,
                amount INTEGER NOT NULL CHECK (amount > 0),
                date TEXT NOT NULL, note TEXT, created_at INTEGER NOT NULL)''');
            await db.execute(
              'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
            );
            await db.execute('''
              CREATE TABLE interest_terms (
                debt_id INTEGER PRIMARY KEY REFERENCES debts(id) ON DELETE CASCADE,
                rate_ppm INTEGER NOT NULL CHECK (rate_ppm > 0),
                rate_unit TEXT NOT NULL CHECK (rate_unit IN ('month', 'year')),
                method TEXT NOT NULL CHECK (method IN ('declining', 'fixed')),
                term_months INTEGER NOT NULL CHECK (term_months >= 1),
                created_at INTEGER NOT NULL)''');
          },
        ),
      );
      await v2.insert('contacts', {'name': 'An', 'created_at': 1});
      await v2.insert('debts', {
        'contact_id': 1,
        'direction': 'lend',
        'principal': 10000000,
        'date': '2026-06-21',
        'due_date': '2027-06-21',
        'created_at': 2,
      });
      await v2.insert('interest_terms', {
        'debt_id': 1,
        'rate_ppm': 27800,
        'rate_unit': 'month',
        'method': 'fixed',
        'term_months': 12,
        'created_at': 3,
      });
      await v2.close();
    }

    test('dòng lãi của v2 còn nguyên và nhận MẶC ĐỊNH = hành vi cũ', () async {
      await buildV2();

      final db = await AppDatabase(path: path).database;

      expect(await db.getVersion(), 3);
      final row = (await db.query('interest_terms')).single;
      expect(row['rate_ppm'], 27800);
      expect(row['method'], 'fixed');
      expect(row['term_months'], 12);
      // Bốn cột mới: không kép, mốc từ ngày phát sinh, không lãi quá hạn riêng.
      expect(row['compound'], 0);
      expect(row['starts_from'], 'date');
      expect(row['overdue_rate_ppm'], isNull);
      expect(row['overdue_rate_unit'], isNull);
      await db.close();
    });

    test(
      'bảng của CÀI MỚI giống hệt bảng ĐÃ NÂNG CẤP (cột, kiểu, mặc định, ràng buộc)',
      () async {
        await buildV2();
        final upgraded = await AppDatabase(path: path).database;
        final fresh = await AppDatabase(path: '${dir.path}/fresh3.db').database;

        Future<List<Map<String, Object?>>> shape(Database db) async =>
            [
              for (final c in await db.rawQuery(
                'PRAGMA table_info(interest_terms)',
              ))
                {
                  'name': c['name'],
                  'type': c['type'],
                  'notnull': c['notnull'],
                  'dflt': c['dflt_value'],
                  'pk': c['pk'],
                },
            ]..sort(
              (a, b) => (a['name']! as String).compareTo(b['name']! as String),
            );

        expect(await shape(fresh), await shape(upgraded));
        await upgraded.close();
        await fresh.close();
      },
    );

    test(
      'sau nâng cấp ghi được tuỳ chọn nâng cao và ràng buộc cột được ép',
      () async {
        await buildV2();
        final db = await AppDatabase(path: path).database;

        await db.update('interest_terms', {
          'method': 'declining',
          'compound': 1,
          'starts_from': 'due_date',
        });
        expect((await db.query('interest_terms')).single['compound'], 1);

        // Mỗi cột có CHECK riêng: giá trị lạ bị DB từ chối, không lưu.
        for (final bad in [
          {'compound': 2},
          {'starts_from': 'someday'},
          {'overdue_rate_ppm': 0},
          {'overdue_rate_unit': 'week'},
        ]) {
          expect(
            () => db.update('interest_terms', bad),
            throwsA(isA<DatabaseException>()),
            reason: '$bad',
          );
        }
        await db.close();
      },
    );

    test(
      'xoá khoản vẫn xoá điều khoản sau khi thêm cột (cascade còn nguyên)',
      () async {
        await buildV2();
        final db = await AppDatabase(path: path).database;

        await db.delete('debts', where: 'id = 1');

        expect(await db.query('interest_terms'), isEmpty);
        await db.close();
      },
    );
  });
}
