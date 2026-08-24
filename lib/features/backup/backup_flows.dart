/// The two halves of backup, as the flows `BF-EXP-01` and `BF-EXP-02` describe.
///
/// They are in one file because they call each other: an import offers to export
/// first (`AF-02` of `BF-EXP-02`), and that offer is the mechanism that turns
/// overwriting the whole book from irreversible into reversible. Splitting them
/// would hide the most important relationship either one has.
library;

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/widgets/app_toast.dart';
import '../../data/backup/backup_codec.dart';
import '../../data/repositories/backup_repository.dart';
import '../../providers/app_providers.dart';
import 'widgets/export_summary_dialog.dart';
import 'widgets/import_confirm_dialog.dart';

/// Timestamp in the filename, down to the minute.
///
/// `EC-07` — two exports on the same day must not overwrite each other, so a
/// date alone is not enough. Minutes are; nobody exports twice in one minute by
/// accident, and if they do the second is identical anyway.
final DateFormat _fileStamp = DateFormat('yyyy-MM-dd-HHmm');

/// `BF-EXP-01`. Builds the file, shows what is in it, then hands it to whatever
/// the user picks.
///
/// Returns `true` once a file has actually been produced and offered — the
/// import flow uses that to know the user has a safety copy before it overwrites
/// anything.
Future<bool> exportBook(BuildContext context, WidgetRef ref) async {
  final snapshot = ref.read(bookSnapshotProvider);

  // Loading is not "an empty book". Exporting mid-load would write a file with
  // every payment missing, and it would look entirely normal right up until
  // somebody restored it.
  if (snapshot is! AsyncData) {
    AppToast.error(
      context,
      snapshot.hasError
          ? 'Không đọc được sổ để xuất: ${snapshot.error}'
          : 'Sổ đang tải, thử lại sau một giây.',
    );
    return false;
  }

  final book = snapshot.requireValue;
  final now = DateTime.now();
  final text = encodeSnapshot(book, exportedAt: now.millisecondsSinceEpoch);

  final counts = (
    contacts: book.contacts.length,
    debts: book.debts.length,
    payments: book.payments.length,
  );

  // Step 3 of the main flow, and the step most likely to be dropped as
  // decoration. It is not: a cheerful "đã xuất xong!" over an **empty** file is
  // the worst outcome this feature has, because the user files the backup away
  // and finds out on the one day they need it. These counts are the only thing
  // they can check against the book they just had open.
  final confirmed = await showExportSummaryDialog(
    context,
    counts: counts,
    hasPayeeAccount: hasPayee(book.settings),
  );
  if (confirmed != true || !context.mounted) return false;

  try {
    final directory = await getTemporaryDirectory();
    final file = File(
      p.join(directory.path, 'so-ghi-no-${_fileStamp.format(now)}.json'),
    );
    await file.writeAsString(text, flush: true);

    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Sao lưu Sổ Ghi Nợ',
        text:
            'Bản sao lưu sổ nợ — ${counts.contacts} đối tác, '
            '${counts.debts} khoản nợ, ${counts.payments} lần trả. '
            'Giữ file này để khôi phục trên máy khác.',
      ),
    );

    if (!context.mounted) return true;
    switch (result.status) {
      // `EC-06` — cancelling at the system sheet is a choice, not a failure. The
      // file exists either way, which is why this still returns `true`.
      case ShareResultStatus.dismissed:
        break;
      case ShareResultStatus.success:
        AppToast.success(context, 'Đã xuất bản sao lưu.');
      // `EC-05` — name the path instead of reporting a failure the user cannot
      // act on.
      case ShareResultStatus.unavailable:
        AppToast.error(
          context,
          'Không có ứng dụng nào nhận file. Đã lưu tại ${file.path}',
        );
    }
    return true;
  } catch (error) {
    // Rule 9 — the call site catches, because an imperative failure never lands
    // in an `AsyncValue`.
    if (context.mounted) {
      AppToast.error(context, 'Không xuất được: $error');
    }
    return false;
  }
}

/// `BF-EXP-02`. Picks a file, validates all of it, then replaces the book.
///
/// The order below is the whole point: **read and check everything, ask, then
/// write once**. Nothing touches the database until the user has seen both what
/// is coming in and what is going away.
Future<void> importBook(BuildContext context, WidgetRef ref) async {
  final file = await FilePicker.pickFile(dialogTitle: 'Chọn file sao lưu');
  // `AF-03` — backing out of the picker ends the flow silently.
  if (file == null || !context.mounted) return;

  final String text;
  try {
    // `utf8.decode`, never `String.fromCharCodes`. The latter reads each byte
    // as one code unit, so every Vietnamese character in a name or a note comes
    // back as mojibake — and the file would still parse, so the corruption
    // would land in the database looking like data.
    text = utf8.decode(await file.readAsBytes());
  } catch (error) {
    if (context.mounted) AppToast.error(context, 'Không đọc được file: $error');
    return;
  }

  final BackupData data;
  try {
    // `BR-32` — the entire file is validated here, before a single row is
    // written. `EC-01`, `EC-03`, `EC-04`, `EC-05`, `EC-06`, `EC-08` all end up
    // as a `BackupError` whose message is already written for a person.
    data = decodeBackup(text);
  } on BackupError catch (error) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Không nhập được file này'),
        content: Text(error.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
    return;
  }

  final repo = ref.read(backupRepositoryProvider);

  // Loops so `AF-02` can return to this exact point. Exporting first must not
  // cost the user their file selection — making them pick it again would be
  // punishing them for being careful.
  while (true) {
    final BookCounts current;
    try {
      current = await repo.counts();
    } catch (error) {
      if (context.mounted) {
        AppToast.error(context, 'Không đọc được sổ hiện tại: $error');
      }
      return;
    }
    if (!context.mounted) return;

    final choice = await showImportConfirmDialog(
      context,
      incoming: countsOf(data),
      current: current,
      exportedAt: data.exportedAt,
      incomingHasPayee: hasPayee(data.settings),
    );
    if (!context.mounted) return;

    switch (choice) {
      // `AF-04` — no confirmation means the book is untouched, full stop.
      case null:
      case ImportChoice.cancel:
        return;

      // `AF-02` — export the current book, then come straight back here with the
      // same file still pending.
      case ImportChoice.exportFirst:
        await exportBook(context, ref);
        if (!context.mounted) return;
        continue;

      case ImportChoice.replace:
        try {
          await repo.restore(data);
        } catch (error) {
          // `EC-11` — the transaction rolled back, so the old book is intact.
          // Saying so is the useful part: the user needs to know they did not
          // lose anything.
          if (context.mounted) {
            AppToast.error(
              context,
              'Nhập thất bại nên sổ cũ vẫn nguyên: $error',
            );
          }
          return;
        }

        // Every id in the book just changed. All four caches are stale at once,
        // and any screen still open on a debt must notice it is gone (`EC-10`).
        invalidateEverything(ref);

        if (!context.mounted) return;
        final counts = countsOf(data);
        AppToast.success(
          context,
          'Đã nhập ${counts.contacts} đối tác, ${counts.debts} khoản nợ, '
          '${counts.payments} lần trả.',
        );
        return;
    }
  }
}
