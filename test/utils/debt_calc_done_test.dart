import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// `DebtCalc.isDone` / `DebtCalc.isContactDone` — `BR-48`, `BF-OVW-05`.
///
/// These two decide what gets folded out of sight in Sổ nợ and in a contact's
/// ledger. Folding the wrong thing does not show an error: it just quietly moves
/// a person who still owes money under a "Đã sạch nợ" row. So every way the
/// answer could be read off a *nearby* value — `status`, the net balance, "has
/// no debts" — has a test here that the nearby value would fail.
void main() {
  Debt debt({
    int id = 1,
    DebtDirection direction = DebtDirection.lend,
    int principal = 500000,
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    dueDate: dueDate,
    createdAt: 0,
  );

  Payment payment({
    required int id,
    required int debtId,
    required int amount,
  }) => Payment(
    id: id,
    debtId: debtId,
    amount: amount,
    date: '2026-08-20',
    createdAt: 0,
  );

  group('isDone — một khoản (BR-48)', () {
    test('chưa trả đồng nào thì CHƯA xong', () {
      expect(DebtCalc.isDone(debt(), const []), isFalse);
    });

    test('trả MỘT PHẦN thì CHƯA xong (BR-14)', () {
      final pays = [payment(id: 1, debtId: 1, amount: 200000)];
      expect(DebtCalc.isDone(debt(), pays), isFalse);
    });

    test('trả ĐÚNG BẰNG gốc thì xong', () {
      final pays = [payment(id: 1, debtId: 1, amount: 500000)];
      expect(DebtCalc.isDone(debt(), pays), isTrue);
    });

    test('trả nhiều lần cộng lại đúng bằng gốc thì xong', () {
      final pays = [
        payment(id: 1, debtId: 1, amount: 200000),
        payment(id: 2, debtId: 1, amount: 300000),
      ];
      expect(DebtCalc.isDone(debt(), pays), isTrue);
    });

    test(
      'TRẢ DƯ thì CHƯA xong dù status là đã tất toán — số âm là tiền còn treo '
      '(BR-15, BR-48)',
      () {
        final d = debt();
        final pays = [payment(id: 1, debtId: 1, amount: 550000)];
        // The nearby value that would get this wrong.
        expect(DebtCalc.status(d, pays), DebtStatus.settled);
        expect(DebtCalc.isDone(d, pays), isFalse);
      },
    );

    test('tất toán SAU HẠN vẫn là xong (BR-16)', () {
      final d = debt(dueDate: '2026-08-10');
      final pays = [payment(id: 1, debtId: 1, amount: 500000)]; // ngày 20/08
      expect(DebtCalc.isDone(d, pays), isTrue);
    });

    test('lần trả của khoản KHÁC không làm khoản này xong', () {
      final pays = [payment(id: 1, debtId: 2, amount: 500000)];
      expect(DebtCalc.isDone(debt(id: 1), pays), isFalse);
    });

    test('chiều đi vay theo đúng quy tắc như chiều cho vay', () {
      final d = debt(direction: DebtDirection.borrow);
      expect(
        DebtCalc.isDone(d, [payment(id: 1, debtId: 1, amount: 500000)]),
        isTrue,
      );
      expect(
        DebtCalc.isDone(d, [payment(id: 1, debtId: 1, amount: 499999)]),
        isFalse,
      );
    });
  });

  group('isContactDone — một đối tác (BR-48)', () {
    test('CHƯA CÓ KHOẢN NÀO thì CHƯA sạch nợ — chưa từng nợ khác đã trả xong '
        '(EC-01, AC-OVW-05-03)', () {
      expect(DebtCalc.isContactDone(const <Debt>[], const []), isFalse);
    });

    test('mọi khoản đều trả đúng bằng gốc thì sạch nợ (AC-OVW-05-01)', () {
      final debts = [debt(id: 1), debt(id: 2, principal: 300000)];
      final pays = [
        payment(id: 1, debtId: 1, amount: 500000),
        payment(id: 2, debtId: 2, amount: 300000),
      ];
      expect(DebtCalc.isContactDone(debts, pays), isTrue);
    });

    test('còn MỘT khoản trả một phần thì CHƯA sạch nợ (EC-03)', () {
      final debts = [debt(id: 1), debt(id: 2)];
      final pays = [
        payment(id: 1, debtId: 1, amount: 500000),
        payment(id: 2, debtId: 2, amount: 100000),
      ];
      expect(DebtCalc.isContactDone(debts, pays), isFalse);
    });

    test(
      'một khoản xong + một khoản TRẢ DƯ thì CHƯA sạch nợ (EC-02, AC-OVW-05-04)',
      () {
        final debts = [debt(id: 1), debt(id: 2)];
        final pays = [
          payment(id: 1, debtId: 1, amount: 500000),
          payment(id: 2, debtId: 2, amount: 550000),
        ];
        expect(DebtCalc.isContactDone(debts, pays), isFalse);
      },
    );

    test('HAI CHIỀU: cho vay xong hết, đi vay còn một khoản → CHƯA sạch nợ '
        '(EC-05, AC-OVW-05-10)', () {
      final debts = [
        debt(id: 1),
        debt(id: 2, direction: DebtDirection.borrow, principal: 300000),
      ];
      final pays = [payment(id: 1, debtId: 1, amount: 500000)];
      expect(DebtCalc.isContactDone(debts, pays), isFalse);
    });

    test('HAI CHIỀU đều xong hết thì sạch nợ', () {
      final debts = [
        debt(id: 1),
        debt(id: 2, direction: DebtDirection.borrow, principal: 300000),
      ];
      final pays = [
        payment(id: 1, debtId: 1, amount: 500000),
        payment(id: 2, debtId: 2, amount: 300000),
      ];
      expect(DebtCalc.isContactDone(debts, pays), isTrue);
    });

    test('BÙ TRỪ VỀ 0: còn nợ 300k mỗi chiều → số dư ròng 0 nhưng CHƯA sạch nợ '
        '(REQ-2.2, AC-OVW-05-11)', () {
      final debts = [
        debt(id: 1, principal: 300000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 300000),
      ];
      // The nearby value that would get this wrong — and did, once, as a
      // "sạch nợ" label (see contacts_screen_test).
      expect(DebtCalc.contactBalance(1, debts, const []), 0);
      expect(DebtCalc.isContactDone(debts, const []), isFalse);
    });

    test('đọc Iterable lười đúng MỘT lượt', () {
      var reads = 0;
      final lazy = [debt(id: 1)].map((d) {
        reads += 1;
        return d;
      });
      DebtCalc.isContactDone(lazy, [payment(id: 1, debtId: 1, amount: 500000)]);
      expect(reads, 1);
    });
  });
}
