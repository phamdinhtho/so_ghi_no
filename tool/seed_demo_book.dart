import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/backup/backup_codec.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:so_ghi_no/data/repositories/backup_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Turns the demo book into a ready-to-push `so_ghi_no.db`, for **store
/// screenshots only**.
///
///     node docs/play-store-assets/demo-data.gen.js > build/demo/demo-book.json
///     flutter test tool/seed_demo_book.dart
///
/// Then push it onto a **debug** build (`run-as` needs debuggable):
///
///     export MSYS_NO_PATHCONV=1   # Git Bash, or /data/... becomes C:/Program Files/Git/data/...
///     adb -s <device> shell am force-stop com.soghino.so_ghi_no
///     adb -s <device> push build/demo/so_ghi_no.db /data/local/tmp/
///     adb -s <device> shell "run-as com.soghino.so_ghi_no sh -c 'cp /data/local/tmp/so_ghi_no.db databases/'"
///
/// ## One dataset, not two
///
/// The rows are **not** defined here. They live in
/// `docs/play-store-assets/demo-data.gen.js`, which emits the app's own backup
/// JSON, and this file only turns that JSON into a database.
///
/// That split is the whole point. For a while there were two demo books — this
/// file had its own hard-coded rows while the tablet screenshots were shot from
/// the JSON — and the store listing ended up showing **+4.750.000 đ on the
/// phone screenshots and +9.900.000 đ on the tablet ones**. Same app, two
/// different ledgers, on the same page. Nobody would have caught that from
/// reading either file alone.
///
/// ## Why it goes through the real import path
///
/// `decodeBackup` + `BackupRepository.restore` are the same functions
/// `BF-EXP-02` runs when a user imports a book. So the demo data is validated
/// exactly as real input would be — a malformed row fails here rather than
/// producing a screenshot of a book no user could actually have — and the ids
/// in the JSON survive, which matters because payments reference debts by id.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('seed demo book', () async {
    // ABSOLUTE paths, and that is not a style choice: `sqflite_common_ffi`
    // resolves a *relative* database path against its own
    // `.dart_tool/sqflite_common_ffi/databases/`, not the working directory.
    // With a relative path this file created an empty `build/demo`, wrote the
    // real database somewhere else, and then "deleted" a path that never
    // existed — so every run appended to the previous one and the demo book
    // silently doubled.
    final root = Directory.current.path;
    final out = Directory('$root/build/demo');
    await out.create(recursive: true);

    final json = File('${out.path}/demo-book.json');
    if (!json.existsSync()) {
      throw StateError(
        'Thiếu ${json.path}. Chạy trước:\n'
        '  node docs/play-store-assets/demo-data.gen.js > build/demo/demo-book.json',
      );
    }

    final path = '${out.path}/so_ghi_no.db';
    final file = File(path);
    if (file.existsSync()) file.deleteSync();

    final data = decodeBackup(await json.readAsString());

    final db = AppDatabase(path: path);
    await BackupRepository(db).restore(data);

    final counts = await BackupRepository(db).counts();
    // ignore: avoid_print — this file's output is a file plus this line.
    print(
      '  $path  →  ${counts.contacts} đối tác, ${counts.debts} khoản nợ, '
      '${counts.payments} lần trả',
    );

    await (await db.database).close();
  });
}
