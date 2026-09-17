import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/widgets/app_collapse_header.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/features/contact_ledger/contact_ledger_screen.dart';
import 'package:so_ghi_no/features/contact_ledger/widgets/debt_line_row.dart';
import 'package:so_ghi_no/features/delete_settled/delete_selection_bar.dart';

import '../../support/fake_book.dart';

/// `BF-DEBT-05` — the "chọn để xoá" mode on one contact's ledger: who gets a
/// checkbox, how you get in and out, and that it never overlaps settle mode.
///
/// Nothing is deleted in this file; the deleting flow is
/// `test/features/delete_settled/delete_settled_flow_test.dart`.
void main() {
  const nam = Contact(id: 1, name: 'Anh Nam', colorIndex: 0, createdAt: 0);
  const hoa = Contact(id: 2, name: 'Chị Hoa', colorIndex: 1, createdAt: 0);

  /// Anh Nam: two finished debts (one each way), one partly paid, one overpaid.
  /// Chị Hoa: one finished debt — must never be reachable from Nam's ledger.
  FakeBook book({bool withFinished = true, bool withOutstanding = true}) =>
      FakeBook(
        contacts: const [nam, hoa],
        debts: [
          if (withFinished) ...[
            bookDebt(1, principal: 1000000, note: 'sửa xe'),
            bookDebt(
              2,
              direction: DebtDirection.borrow,
              principal: 400000,
              note: 'tiền chợ',
            ),
          ],
          if (withOutstanding)
            bookDebt(
              3,
              principal: 500000,
              note: 'tiền điện',
              dueDate: '2026-09-01',
            ),
          bookDebt(4, principal: 300000, note: 'tiền nước'),
          bookDebt(5, contactId: 2, principal: 700000, note: 'của Hoa'),
        ],
        payments: [
          if (withFinished) ...[
            bookPayment(1, debtId: 1, amount: 600000),
            bookPayment(2, debtId: 1, amount: 400000),
            bookPayment(3, debtId: 2, amount: 400000),
          ],
          if (withOutstanding) bookPayment(4, debtId: 3, amount: 200000),
          bookPayment(5, debtId: 4, amount: 350000), // trả dư
          bookPayment(6, debtId: 5, amount: 700000),
        ],
      );

  Finder rowOf(String note) =>
      find.ancestor(of: find.text(note), matching: find.byType(DebtLineRow));

  Finder checkboxIn(String note) =>
      find.descendant(of: rowOf(note), matching: find.byType(Checkbox));

  Future<void> enterDeleteMode(WidgetTester tester) async {
    await tester.tap(find.text('Chọn để xoá'));
    await tester.pumpAndSettle();
  }

  group('lối vào (REQ-1, REQ-1.1, AC-DEBT-05-14)', () {
    testWidgets('có khoản đã xong -> có "Chọn để xoá"', (tester) async {
      await pumpLedgerOver(tester, book());
      expect(find.text('Chọn để xoá'), findsOneWidget);
    });

    testWidgets('không có khoản đã xong -> không có lối vào', (tester) async {
      await pumpLedgerOver(tester, book(withFinished: false));
      expect(find.text('Chọn để xoá'), findsNothing);
    });

    testWidgets('CHỈ có khoản trả dư -> không có lối vào (BR-49)', (
      tester,
    ) async {
      await pumpLedgerOver(
        tester,
        book(withFinished: false, withOutstanding: false),
      );

      expect(find.text('tiền nước'), findsOneWidget);
      expect(find.text('Chọn để xoá'), findsNothing);
    });
  });

  group('vào chế độ (REQ-2, REQ-2.1, AC-DEBT-05-15)', () {
    testWidgets(
      'nhóm đang thu gọn mở ra, và KHÔNG thu lại được khi đang chọn',
      (tester) async {
        await pumpLedgerOver(tester, book());
        expect(find.text('sửa xe'), findsNothing); // đang thu gọn

        await enterDeleteMode(tester);

        expect(find.text('sửa xe'), findsOneWidget);
        expect(find.text('tiền chợ'), findsOneWidget);
        // Dòng nhóm thành tiêu đề thường: không còn nút thu gọn nào để bấm.
        expect(find.byType(AppCollapseHeader), findsNothing);
        await tester.tap(find.text('Đã tất toán · 2 khoản'));
        await tester.pumpAndSettle();
        expect(find.text('sửa xe'), findsOneWidget);
      },
    );

    testWidgets('ô tích CHỈ ở khoản đã xong — không ở khoản còn nợ, không ở '
        'khoản trả dư (AC-DEBT-05-01, -02)', (tester) async {
      await pumpLedgerOver(tester, book());
      await enterDeleteMode(tester);

      expect(find.byType(Checkbox), findsNWidgets(2));
      expect(checkboxIn('sửa xe'), findsOneWidget);
      expect(checkboxIn('tiền chợ'), findsOneWidget);
      expect(checkboxIn('tiền điện'), findsNothing);
      expect(checkboxIn('tiền nước'), findsNothing);
    });

    testWidgets('khoản đã xong mà từng quá hạn vẫn có ô tích (AC-DEBT-05-03)', (
      tester,
    ) async {
      final b = FakeBook(
        contacts: const [nam],
        debts: [
          bookDebt(
            1,
            principal: 500000,
            note: 'trả muộn',
            dueDate: '2026-03-01',
          ),
        ],
        payments: [bookPayment(1, debtId: 1, amount: 500000)],
      );
      await pumpLedgerOver(tester, b);
      await enterDeleteMode(tester);

      expect(checkboxIn('trả muộn'), findsOneWidget);
      expect(find.textContaining('quá hạn'), findsNothing);
    });
  });

  group('chọn (REQ-2.3, REQ-3, REQ-3.1, REQ-3.2)', () {
    testWidgets('chạm dòng đã xong là TÍCH, không mở chi tiết', (tester) async {
      await pumpLedgerOver(tester, book());
      await enterDeleteMode(tester);

      await tester.tap(find.text('sửa xe'));
      await tester.pumpAndSettle();

      expect(find.text('Đang chọn 1 khoản'), findsOneWidget);
      expect(find.text('Chi tiết khoản nợ'), findsNothing);
    });

    testWidgets('chạm dòng còn nợ vẫn MỞ chi tiết như thường', (tester) async {
      await pumpLedgerOver(tester, book());
      await enterDeleteMode(tester);

      await tester.tap(find.text('tiền điện'));
      await tester.pumpAndSettle();

      expect(find.text('Chi tiết khoản nợ'), findsOneWidget);
    });

    testWidgets('Chọn tất cả chỉ tích đúng 2 khoản đã xong của người này; bấm '
        'lần nữa bỏ hết', (tester) async {
      await pumpLedgerOver(tester, book());
      await enterDeleteMode(tester);

      await tester.tap(find.text('Chọn tất cả'));
      await tester.pumpAndSettle();
      expect(find.text('Đang chọn 2 khoản'), findsOneWidget);
      expect(find.text('Bỏ chọn tất cả'), findsOneWidget);

      await tester.tap(find.text('Bỏ chọn tất cả'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa chọn khoản nào'), findsOneWidget);
    });

    testWidgets('chưa chọn gì: Xoá bị vô hiệu (AC-DEBT-05-18)', (tester) async {
      final b = book();
      await pumpLedgerOver(tester, b);
      await enterDeleteMode(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Xoá'),
      );
      expect(button.onPressed, isNull);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('hai chế độ chọn không chồng nhau (REQ-4, AC-DEBT-05-16)', () {
    testWidgets('đang chọn để tất toán -> không có "Chọn để xoá"', (
      tester,
    ) async {
      await pumpLedgerOver(tester, book());

      await tester.tap(find.text('Chọn để tất toán'));
      await tester.pumpAndSettle();

      expect(find.text('Chọn để xoá'), findsNothing);
    });

    testWidgets('đang chọn để xoá -> không có "Chọn để tất toán", không có ô '
        'tích nào cho khoản còn nợ', (tester) async {
      await pumpLedgerOver(tester, book());
      await enterDeleteMode(tester);

      expect(find.text('Chọn để tất toán'), findsNothing);
      expect(find.text('Sửa đối tác'), findsNothing);
      expect(find.byTooltip('Sửa đối tác'), findsNothing);
      expect(find.text('Ghi nợ'), findsNothing);
      expect(checkboxIn('tiền điện'), findsNothing);
    });
  });

  group('thoát chế độ (REQ-5, REQ-5.1, AC-DEBT-05-13)', () {
    testWidgets('Xong: bỏ hết tích, không xoá gì; bật lại thì trống', (
      tester,
    ) async {
      final b = book();
      await pumpLedgerOver(tester, b);
      await enterDeleteMode(tester);
      await tester.tap(find.text('Chọn tất cả'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xong'));
      await tester.pumpAndSettle();
      expect(find.byType(DeleteSelectionBar), findsNothing);
      expect(find.byType(Checkbox), findsNothing);

      await enterDeleteMode(tester);
      expect(find.text('Chưa chọn khoản nào'), findsOneWidget);
      verifyNever(() => b.debtRepo.deleteMany(any()));
    });

    testWidgets('back của hệ thống thoát CHẾ ĐỘ, không thoát MÀN', (
      tester,
    ) async {
      final b = book();
      await pumpLedgerOver(tester, b);
      await enterDeleteMode(tester);
      await tester.tap(find.text('sửa xe'));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ContactLedgerScreen), findsOneWidget);
      expect(find.byType(DeleteSelectionBar), findsNothing);
      verifyNever(() => b.debtRepo.deleteMany(any()));

      // Hết chế độ rồi thì back rời màn như thường.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ContactLedgerScreen), findsNothing);
      expect(find.text('mở sổ'), findsOneWidget);
    });

    testWidgets('rời màn rồi mở lại: không còn chế độ, không còn tích', (
      tester,
    ) async {
      await pumpLedgerOver(tester, book());
      await enterDeleteMode(tester);
      await tester.tap(find.text('Chọn tất cả'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xong'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('mở sổ'));
      await tester.pumpAndSettle();

      expect(find.byType(DeleteSelectionBar), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
    });
  });
}
