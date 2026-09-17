import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/features/contact_ledger/contact_ledger_screen.dart';
import 'package:so_ghi_no/features/delete_settled/delete_selection_bar.dart';

import '../../support/fake_book.dart';
import '../../support/money_chars.dart';

/// `BF-DEBT-05` — the whole delete, from "Chọn để xoá" to what is left in the
/// book, through the real screen, dialog, action and notifiers.
///
/// The book sits behind `FakeBook`, which applies the database's delete rules
/// (debts take their payments, a contact takes everything). The SQL doing that
/// for real is pinned in `test/data/repositories/debt_repository_test.dart`.
///
/// ⚠️ `AC-DEBT-05-11` here proves the **screen's** half of all-or-nothing: a
/// delete that throws leaves the book, the mode and the ticks as they were. That
/// a real mid-transaction failure rolls the earlier statements back rests on
/// sqflite's `db.transaction`, which sqflite ffi gives no clean way to break.
void main() {
  const nam = Contact(id: 1, name: 'Anh Nam', colorIndex: 0, createdAt: 0);
  const hoa = Contact(id: 2, name: 'Chị Hoa', colorIndex: 1, createdAt: 0);

  /// Anh Nam: two finished debts (3 payments) and one partly paid.
  /// Chị Hoa: one finished debt, which nothing here may touch.
  FakeBook mixedBook() => FakeBook(
    contacts: const [nam, hoa],
    debts: [
      bookDebt(1, principal: 1000000, note: 'sửa xe'),
      bookDebt(
        2,
        direction: DebtDirection.borrow,
        principal: 400000,
        note: 'tiền chợ',
      ),
      bookDebt(3, principal: 500000, note: 'tiền điện'),
      bookDebt(9, contactId: 2, principal: 700000, note: 'của Hoa'),
    ],
    payments: [
      bookPayment(1, debtId: 1, amount: 600000),
      bookPayment(2, debtId: 1, amount: 400000),
      bookPayment(3, debtId: 2, amount: 400000),
      bookPayment(4, debtId: 3, amount: 200000),
      bookPayment(9, debtId: 9, amount: 700000),
    ],
  );

  /// Anh Nam has only the two finished debts — deleting both empties his book.
  FakeBook finishedOnlyBook() => FakeBook(
    contacts: const [nam, hoa],
    debts: [
      bookDebt(1, principal: 1000000, note: 'sửa xe'),
      bookDebt(
        2,
        direction: DebtDirection.borrow,
        principal: 400000,
        note: 'tiền chợ',
      ),
      bookDebt(9, contactId: 2, principal: 700000, note: 'của Hoa'),
    ],
    payments: [
      bookPayment(1, debtId: 1, amount: 1000000),
      bookPayment(3, debtId: 2, amount: 400000),
      bookPayment(9, debtId: 9, amount: 700000),
    ],
  );

  Finder inDialog(Finder finder) =>
      find.descendant(of: find.byType(AlertDialog), matching: finder);

  /// Enter the mode, tick every finished debt, open the confirmation.
  Future<void> selectAllAndAskToDelete(WidgetTester tester) async {
    await tester.tap(find.text('Chọn để xoá'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn tất cả'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Xoá'));
    await tester.pumpAndSettle();
  }

  Future<void> confirmDelete(WidgetTester tester) async {
    await tester.tap(inDialog(find.widgetWithText(FilledButton, 'Xoá')));
    await tester.pumpAndSettle();
  }

  /// `AppToast` removes itself on a timer; let it run out before the test ends.
  Future<void> drainToasts(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  testWidgets('xoá xong: khoản + lần trả mất, khoản khác và người khác còn '
      'nguyên, tổng tiền KHÔNG đổi, thoát chế độ (AC-DEBT-05-06, BR-22)', (
    tester,
  ) async {
    final book = mixedBook();
    await pumpLedgerOver(tester, book);
    // Số dư của Anh Nam chỉ đến từ khoản còn nợ: 300.000 phải thu.
    final balanceBefore = tester
        .widgetList(find.text(plusMoney('300.000')))
        .length;
    expect(balanceBefore, greaterThan(0));

    await selectAllAndAskToDelete(tester);
    expect(find.text('Xoá 2 khoản đã tất toán?'), findsOneWidget);
    expect(find.text('Kèm theo 3 lần trả đã ghi.'), findsOneWidget);
    await confirmDelete(tester);

    expect(book.debts.map((d) => d.id), unorderedEquals([3, 9]));
    expect(book.payments.map((p) => p.id), unorderedEquals([4, 9]));
    expect(book.contacts, hasLength(2));
    verify(() => book.debtRepo.deleteMany(any())).called(1);
    verifyNever(() => book.contactRepo.delete(any()));

    expect(find.text('Đã xoá 2 khoản đã tất toán'), findsOneWidget);
    expect(find.byType(DeleteSelectionBar), findsNothing);
    expect(find.textContaining('Đã tất toán ·'), findsNothing);
    expect(
      tester.widgetList(find.text(plusMoney('300.000'))).length,
      balanceBefore,
    );
    await drainToasts(tester);
  });

  group('người còn 0 khoản (REQ-10, REQ-10.1)', () {
    testWidgets('KHÔNG bật ô: đối tác ở lại với sổ trống (AC-DEBT-05-08)', (
      tester,
    ) async {
      final book = finishedOnlyBook();
      await pumpLedgerOver(tester, book);

      await selectAllAndAskToDelete(tester);
      expect(find.text('Xoá luôn Anh Nam khỏi sổ'), findsOneWidget);
      await confirmDelete(tester);

      expect(book.contacts.map((c) => c.id), unorderedEquals([1, 2]));
      expect(book.debts.map((d) => d.id), [9]);
      verifyNever(() => book.contactRepo.delete(any()));
      expect(find.byType(ContactLedgerScreen), findsOneWidget);
      expect(find.text('Chưa có khoản nợ nào với Anh Nam'), findsOneWidget);
      await drainToasts(tester);
    });

    testWidgets('BẬT ô: đối tác, khoản và lần trả đều mất, màn tự rời '
        '(AC-DEBT-05-09, BR-09)', (tester) async {
      final book = finishedOnlyBook();
      await pumpLedgerOver(tester, book);

      await selectAllAndAskToDelete(tester);
      await tester.tap(find.text('Xoá luôn Anh Nam khỏi sổ'));
      await tester.pumpAndSettle();
      expect(find.text('Xoá Anh Nam và 2 khoản?'), findsOneWidget);
      await confirmDelete(tester);

      expect(book.contacts.map((c) => c.id), [2]);
      expect(book.debts.map((d) => d.id), [9]);
      expect(book.payments.map((p) => p.id), [9]);
      verifyNever(() => book.debtRepo.deleteMany(any()));

      expect(find.byType(ContactLedgerScreen), findsNothing);
      expect(find.text('mở sổ'), findsOneWidget);
      expect(find.text('Đã xoá Anh Nam và 2 khoản'), findsOneWidget);
      await drainToasts(tester);
    });

    testWidgets('người còn khoản CÒN NỢ: hộp không hỏi xoá đối tác '
        '(AC-DEBT-05-10)', (tester) async {
      await pumpLedgerOver(tester, mixedBook());

      await selectAllAndAskToDelete(tester);

      expect(find.byType(CheckboxListTile), findsNothing);
    });
  });

  testWidgets('xoá THẤT BẠI: không mất gì, còn chế độ, còn tích, câu lỗi nói '
      'rõ chưa khoản nào bị xoá (AC-DEBT-05-11, BR-51)', (tester) async {
    final book = mixedBook()..failDeletesWith = Exception('disk I/O error');
    await pumpLedgerOver(tester, book);

    await selectAllAndAskToDelete(tester);
    await confirmDelete(tester);

    expect(book.debts, hasLength(4));
    expect(book.payments, hasLength(5));
    expect(find.textContaining('chưa khoản nào bị xoá'), findsOneWidget);
    expect(find.byType(DeleteSelectionBar), findsOneWidget);
    expect(find.text('Đang chọn 2 khoản'), findsOneWidget);
    await drainToasts(tester);
  });

  testWidgets('Huỷ: không mất gì, còn tích để sửa lại (AC-DEBT-05-12)', (
    tester,
  ) async {
    final book = mixedBook();
    await pumpLedgerOver(tester, book);

    await selectAllAndAskToDelete(tester);
    await tester.tap(inDialog(find.text('Huỷ')));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(book.debts, hasLength(4));
    verifyNever(() => book.debtRepo.deleteMany(any()));
    expect(find.text('Đang chọn 2 khoản'), findsOneWidget);
  });

  testWidgets('Xuất sổ trước rồi thôi: quay lại ĐÚNG hộp xoá, chưa xoá gì '
      '(AC-DEBT-05-04, REQ-6.2)', (tester) async {
    final book = mixedBook();
    await pumpLedgerOver(tester, book);

    await selectAllAndAskToDelete(tester);
    await tester.tap(find.text('Xuất sổ trước'));
    await tester.pumpAndSettle();

    // Hộp tóm tắt của `BF-EXP-01` — dừng ở đây, trước khay chia sẻ của hệ thống.
    expect(find.text('Bản sao lưu này gồm'), findsOneWidget);
    await tester.tap(inDialog(find.text('Huỷ')));
    await tester.pumpAndSettle();

    expect(find.text('Xoá 2 khoản đã tất toán?'), findsOneWidget);
    expect(find.text('Kèm theo 3 lần trả đã ghi.'), findsOneWidget);
    verifyNever(() => book.debtRepo.deleteMany(any()));
    expect(book.debts, hasLength(4));

    // Và từ đó vẫn xoá được như thường.
    await confirmDelete(tester);
    expect(book.debts.map((d) => d.id), unorderedEquals([3, 9]));
    await drainToasts(tester);
  });
}
