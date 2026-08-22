import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';

/// Round-trips settings through a real in-memory sqflite database.
///
/// Worth testing against real SQL rather than a mock because the interesting
/// behaviours are SQL behaviours: that a second save **replaces** rather than
/// duplicating a key (the table is `key TEXT PRIMARY KEY` plus
/// `ConflictAlgorithm.replace`, and losing either one would let rows pile up
/// silently), and that an empty table yields the defaults instead of throwing.
void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    db = AppDatabase(path: inMemoryDatabasePath);
    repo = SettingsRepository(db);
  });

  tearDown(() => db.close());

  test('bảng rỗng -> giá trị mặc định, không throw', () async {
    final loaded = await repo.load();

    expect(loaded.themeMode, ThemeMode.system);
    expect(loaded.currencyCode, 'VND');
  });

  test('lưu rồi đọc lại giữ nguyên CẢ HAI cài đặt', () async {
    // Cả hai cùng một lượt: `save` ghi mọi key trong một transaction, nên một
    // bug ở đó sẽ để lại nửa cũ nửa mới.
    await repo.save(
      const AppSettings(themeMode: ThemeMode.dark, currencyCode: 'USD'),
    );

    final loaded = await repo.load();
    expect(loaded.themeMode, ThemeMode.dark);
    expect(loaded.currencyCode, 'USD');
  });

  test('lưu lần hai GHI ĐÈ, không nhân thêm dòng', () async {
    // Nếu `key TEXT PRIMARY KEY` hoặc `ConflictAlgorithm.replace` bị bỏ, mỗi
    // lần đổi cài đặt lại thêm một dòng và `load()` sẽ đọc dòng nào tuỳ thứ tự
    // — không lỗi, chỉ là cài đặt thỉnh thoảng "quay về giá trị cũ".
    await repo.save(const AppSettings(themeMode: ThemeMode.dark));
    await repo.save(const AppSettings(themeMode: ThemeMode.light));

    final rows = await (await db.database).query('settings');
    expect(rows, hasLength(AppSettings().toRows().length));
    expect((await repo.load()).themeMode, ThemeMode.light);
  });

  test('mọi ThemeMode đi vòng tròn được', () async {
    for (final mode in ThemeMode.values) {
      await repo.save(AppSettings(themeMode: mode));
      expect((await repo.load()).themeMode, mode, reason: mode.name);
    }
  });

  test('mã đơn vị tiền lạ được lưu nguyên văn và đọc lại nguyên văn', () async {
    // Repository là CRUD, không phán xét: việc quy một mã lạ về mặc định là
    // của `Currency.fromCode` ở tầng trên. Nếu repository tự "sửa" dữ liệu ở
    // đây thì một bản app mới hơn ghi mã mới sẽ bị bản cũ ghi đè mất.
    await repo.save(const AppSettings(currencyCode: 'BTC'));

    expect((await repo.load()).currencyCode, 'BTC');
  });

  test('cài đặt tồn tại độc lập với dữ liệu nghiệp vụ', () async {
    // AC-SET-01-06 ở tầng dữ liệu: ghi cài đặt không được chạm ba bảng kia.
    await repo.save(const AppSettings(themeMode: ThemeMode.dark));

    final database = await db.database;
    for (final table in ['contacts', 'debts', 'payments']) {
      expect(await database.query(table), isEmpty, reason: table);
    }
  });
}
