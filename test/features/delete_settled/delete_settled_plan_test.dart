import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/features/delete_settled/delete_settled_plan.dart';

/// `planDeleteSettled` — the one place that decides which debts a bulk delete
/// removes (`BF-DEBT-05`).
///
/// This is where the three money/status boundaries the bulk delete depends on
/// are pinned — partial payment, paid exactly, **overpaid** — because this is
/// where `DebtCalc.isDone` turns into "deleted or not". A green widget test
/// would not substitute: a dialog can show the right count while the plan
/// behind it deletes an overpaid debt.
void main() {
  const nam = 1;
  const hung = 2;

  Debt debt(
    int id, {
    int contactId = nam,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    dueDate: dueDate,
    createdAt: 0,
  );

  var nextPaymentId = 1;
  Payment pay(int debtId, int amount) => Payment(
    id: nextPaymentId++,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 0,
  );

  DeleteSettledPlan plan({
    int contactId = nam,
    required Set<int> ticked,
    required List<Debt> debts,
    required List<Payment> payments,
  }) => planDeleteSettled(
    contactId: contactId,
    ticked: ticked,
    debts: debts,
    payments: payments,
  );

  group('chỉ khoản ĐÃ XONG vào kế hoạch (BR-48, BR-49)', () {
    test('chưa trả và trả một phần bị loại — kể cả khi đã quá hạn '
        '(AC-DEBT-05-01, BR-14)', () {
      final done = debt(1);
      final unpaid = debt(2, dueDate: '2026-08-05');
      final partial = debt(3, dueDate: '2026-08-05');
      final result = plan(
        ticked: {1, 2, 3},
        debts: [done, unpaid, partial],
        payments: [pay(1, 1000000), pay(3, 400000)],
      );

      expect(result.debtIds, {1});
    });

    test('trả ĐÚNG BẰNG gốc qua nhiều lần trả thì vào', () {
      final result = plan(
        ticked: {1},
        debts: [debt(1)],
        payments: [pay(1, 700000), pay(1, 300000)],
      );

      expect(result.debtIds, {1});
    });

    test('TRẢ DƯ bị loại dù đã tất toán — còn tiền treo giữa hai người '
        '(AC-DEBT-05-02, BR-15)', () {
      final result = plan(
        ticked: {1, 2},
        debts: [debt(1), debt(2, principal: 500000)],
        payments: [pay(1, 1200000), pay(2, 500000)],
      );

      expect(result.debtIds, {2});
      // Gốc của khoản trả dư không được lọt vào con số hộp xác nhận in ra.
      expect(result.lendPrincipal, 500000);
    });

    test('tất toán SAU HẠN vẫn là đã xong (AC-DEBT-05-03, BR-16)', () {
      final result = plan(
        ticked: {1},
        debts: [debt(1, dueDate: '2026-03-01')],
        payments: [pay(1, 1000000)],
      );

      expect(result.debtIds, {1});
    });
  });

  group('con số cho hộp xác nhận (BR-50)', () {
    test('đếm đủ lần trả của các khoản trong kế hoạch, bỏ lần trả của khoản '
        'khác (AC-DEBT-05-04)', () {
      final result = plan(
        ticked: {1, 2},
        debts: [debt(1), debt(2, principal: 300000), debt(3)],
        payments: [
          pay(1, 250000),
          pay(1, 250000),
          pay(1, 500000),
          pay(2, 100000),
          pay(2, 200000),
          pay(3, 50000), // khoản 3 không được chọn
        ],
      );

      expect(result.debtIds, {1, 2});
      expect(result.paymentCount, 5);
    });

    test('một người, khoản đã xong ở CẢ HAI CHIỀU: vào hết, gốc tách riêng '
        '(AC-DEBT-05-05, BR-21)', () {
      final result = plan(
        ticked: {1, 2},
        debts: [
          debt(1, direction: DebtDirection.lend, principal: 1000000),
          debt(2, direction: DebtDirection.borrow, principal: 400000),
        ],
        payments: [pay(1, 1000000), pay(2, 400000)],
      );

      expect(result.debtIds, {1, 2});
      expect(result.lendPrincipal, 1000000);
      expect(result.borrowPrincipal, 400000);
    });
  });

  group('wholeContact — hỏi xoá luôn đối tác (REQ-7, REQ-7.1)', () {
    test('tích ĐỦ mọi khoản và tất cả đã xong -> true (AC-DEBT-05-07)', () {
      final result = plan(
        ticked: {1, 2},
        debts: [debt(1), debt(2)],
        payments: [pay(1, 1000000), pay(2, 1000000)],
      );

      expect(result.wholeContact, isTrue);
    });

    test('còn một khoản CÒN NỢ -> false (AC-DEBT-05-10)', () {
      final result = plan(
        ticked: {1, 2, 3},
        debts: [debt(1), debt(2), debt(3)],
        payments: [pay(1, 1000000), pay(2, 1000000), pay(3, 100000)],
      );

      expect(result.debtIds, {1, 2});
      expect(result.wholeContact, isFalse);
    });

    test('còn một khoản TRẢ DƯ -> false (EC-02)', () {
      final result = plan(
        ticked: {1, 2},
        debts: [debt(1), debt(2)],
        payments: [pay(1, 1000000), pay(2, 1500000)],
      );

      expect(result.debtIds, {1});
      expect(result.wholeContact, isFalse);
    });

    test('còn một khoản đã xong mà KHÔNG TÍCH -> false', () {
      final result = plan(
        ticked: {1},
        debts: [debt(1), debt(2)],
        payments: [pay(1, 1000000), pay(2, 1000000)],
      );

      expect(result.wholeContact, isFalse);
    });

    test('khoản của người KHÁC không làm hỏng phép so — chỉ đếm khoản của '
        'đối tác này', () {
      final result = plan(
        ticked: {1},
        debts: [
          debt(1),
          debt(9, contactId: hung),
        ],
        payments: [pay(1, 1000000), pay(9, 100000)],
      );

      expect(result.wholeContact, isTrue);
    });
  });

  group('tích là YÊU CẦU, không phải quyết định (REQ-3.1, REQ-6.3)', () {
    test('khoản đang tích MỞ LẠI (lần trả của nó bị xoá) rơi khỏi mọi con số '
        '(AC-DEBT-05-17, EC-09)', () {
      final debts = [debt(1), debt(2, principal: 600000)];
      final before = [pay(1, 1000000), pay(2, 600000)];
      final first = plan(ticked: {1, 2}, debts: debts, payments: before);
      expect(first.debtIds, {1, 2});

      // Lần trả của khoản 2 bị xoá ở nơi khác → khoản 2 mở lại, nhưng dấu tích
      // của màn vẫn còn.
      final after = before.where((p) => p.debtId != 2).toList();
      final second = plan(ticked: {1, 2}, debts: debts, payments: after);

      expect(second.debtIds, {1});
      expect(second.paymentCount, 1);
      expect(second.lendPrincipal, 1000000);
      expect(second.wholeContact, isFalse);
    });

    test('id của đối tác khác và id không còn trong sổ bị bỏ qua', () {
      final result = plan(
        ticked: {1, 9, 404},
        debts: [
          debt(1),
          debt(9, contactId: hung),
        ],
        payments: [pay(1, 1000000), pay(9, 1000000)],
      );

      expect(result.debtIds, {1});
    });

    test(
      'không tích gì -> kế hoạch rỗng, mọi con số bằng 0 (AC-DEBT-05-18)',
      () {
        final result = plan(
          ticked: const {},
          debts: [debt(1)],
          payments: [pay(1, 1000000)],
        );

        expect(result.debtIds, isEmpty);
        expect(result.paymentCount, 0);
        expect(result.lendPrincipal, 0);
        expect(result.borrowPrincipal, 0);
        // Kế hoạch rỗng không bao giờ được hỏi xoá đối tác.
        expect(result.wholeContact, isFalse);
      },
    );
  });
}
