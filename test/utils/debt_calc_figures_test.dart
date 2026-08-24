import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// `figures` computes in one pass what five separate functions compute
/// separately. That makes it a **second implementation of the same rules**, so
/// the tests that matter most here are the equivalence ones: if `figures` ever
/// disagrees with `remaining`/`status`/`isOverdue`/`daysOverdue`, the file has
/// exactly the defect it exists to prevent.
void main() {
  final today = DateTime(2026, 8, 22);

  Debt debt({
    int id = 1,
    int contactId = 1,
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

  Payment payment({int id = 1, int debtId = 1, required int amount}) => Payment(
    id: id,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 0,
  );

  group('figures — tương đương với các hàm rời', () {
    /// Every interesting combination: unpaid / partial / exact / overpaid,
    /// each with no due date, due today, due yesterday, and both directions.
    final scenarios = <(String, Debt, List<Payment>)>[
      ('chưa trả, không hạn', debt(), const []),
      ('chưa trả, hạn hôm nay', debt(dueDate: '2026-08-22'), const []),
      ('chưa trả, hạn hôm qua', debt(dueDate: '2026-08-21'), const []),
      (
        'trả một phần, hạn hôm qua',
        debt(dueDate: '2026-08-21'),
        [payment(amount: 400000)],
      ),
      (
        'trả đúng bằng, hạn hôm qua',
        debt(dueDate: '2026-08-21'),
        [payment(amount: 1000000)],
      ),
      (
        'TRẢ DƯ, hạn hôm qua',
        debt(dueDate: '2026-08-21'),
        [payment(amount: 1200000)],
      ),
      (
        'nhiều lần trả nhỏ',
        debt(),
        [for (var i = 0; i < 10; i++) payment(id: i, amount: 100000)],
      ),
      (
        'chiều borrow, trả một phần, quá hạn',
        debt(direction: DebtDirection.borrow, dueDate: '2026-07-01'),
        [payment(amount: 300000)],
      ),
      (
        'payment của khoản khác không tính',
        debt(),
        [payment(id: 9, debtId: 99, amount: 5000000)],
      ),
    ];

    for (final (label, d, payments) in scenarios) {
      test('khớp hoàn toàn: $label', () {
        final f = DebtCalc.figures(d, payments, today);

        expect(f.paid, DebtCalc.paid(d, payments), reason: 'paid');
        expect(
          f.remaining,
          DebtCalc.remaining(d, payments),
          reason: 'remaining',
        );
        expect(f.status, DebtCalc.status(d, payments), reason: 'status');
        expect(
          f.isOverdue,
          DebtCalc.isOverdue(d, payments, today),
          reason: 'isOverdue',
        );
        expect(
          f.daysOverdue,
          DebtCalc.daysOverdue(d, payments, today),
          reason: 'daysOverdue',
        );
      });
    }
  });

  group('figures — các biên tiền', () {
    test('TRẢ DƯ: remaining ÂM, không kẹp về 0 (BR-15)', () {
      final f = DebtCalc.figures(debt(principal: 1000000), [
        payment(amount: 1200000),
      ], today);
      expect(f.remaining, -200000);
      expect(f.status, DebtStatus.settled);
    });

    test('trả ĐÚNG BẰNG: remaining đúng 0, settled', () {
      final f = DebtCalc.figures(debt(principal: 1000000), [
        payment(amount: 1000000),
      ], today);
      expect(f.remaining, 0);
      expect(f.status, DebtStatus.settled);
    });

    test('quá hạn + trả một phần: isOverdue true (BR-19)', () {
      final f = DebtCalc.figures(
        debt(principal: 1000000, dueDate: '2026-08-01'),
        [payment(amount: 400000)],
        today,
      );
      expect(f.status, DebtStatus.partial);
      expect(f.isOverdue, isTrue);
      expect(f.daysOverdue, 21);
    });

    test('tất toán thì thoát quá hạn, daysOverdue về 0 (BR-16)', () {
      final f = DebtCalc.figures(
        debt(principal: 1000000, dueDate: '2026-08-01'),
        [payment(amount: 1000000)],
        today,
      );
      expect(f.isOverdue, isFalse);
      expect(f.daysOverdue, 0);
    });

    test('đến hạn hôm nay chưa quá hạn (BR-20)', () {
      final f = DebtCalc.figures(debt(dueDate: '2026-08-22'), const [], today);
      expect(f.isOverdue, isFalse);
    });
  });

  group('contactTotals', () {
    test('net ĐÚNG THEO CẤU TRÚC bằng receivable − payable', () {
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
      ];
      final t = DebtCalc.contactTotals(1, debts, const []);
      expect(t.receivable, 1000000);
      expect(t.payable, 400000);
      expect(t.net, t.receivable - t.payable);
      expect(t.net, 600000);
    });

    test('KHỚP contactBalance — hai màn hình không được ra hai con số', () {
      // Ràng buộc này ở BF-OVW-02 mục 9. Ghim bằng test thay vì bằng refactor,
      // vì `contactBalance` đang được dòng danh sách đối tác dùng.
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
        debt(id: 3, contactId: 99, principal: 7000000),
      ];
      final payments = [payment(id: 1, debtId: 1, amount: 300000)];

      expect(
        DebtCalc.contactTotals(1, debts, payments).net,
        DebtCalc.contactBalance(1, debts, payments),
      );
    });

    test('bù trừ vừa khít: net 0 nhưng HAI tổng thành phần vẫn khác 0', () {
      // Đây là lý do hàm trả về cả ba: một số 0 đơn độc che mất hai khoản
      // 5 triệu còn sống (BR-21).
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 5000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 5000000),
      ];
      final t = DebtCalc.contactTotals(1, debts, const []);
      expect(t.net, 0);
      expect(t.receivable, 5000000);
      expect(t.payable, 5000000);
    });

    test('không tính khoản của đối tác khác', () {
      final debts = [
        debt(id: 1, contactId: 1, principal: 1000000),
        debt(id: 2, contactId: 99, principal: 7000000),
      ];
      final t = DebtCalc.contactTotals(1, debts, const []);
      expect(t.receivable, 1000000);
    });
  });

  group('remainingAfter / overpayBy — xem trước trước khi lưu', () {
    final d = debt(principal: 1000000);

    test('trả một phần: còn lại giảm đúng, không dư', () {
      expect(DebtCalc.remainingAfter(d, const [], 300000), 700000);
      expect(DebtCalc.overpayBy(d, const [], 300000), 0);
    });

    test('trả đúng bằng: còn lại 0, không dư', () {
      expect(DebtCalc.remainingAfter(d, const [], 1000000), 0);
      expect(DebtCalc.overpayBy(d, const [], 1000000), 0);
    });

    test('TRẢ DƯ: còn lại âm, và overpayBy là SỐ DƯ RA', () {
      // overpayBy không phải remaining bị kẹp về 0 — nó là phần vượt, tức con
      // số để in vào câu cảnh báo.
      expect(DebtCalc.remainingAfter(d, const [], 1200000), -200000);
      expect(DebtCalc.overpayBy(d, const [], 1200000), 200000);
    });

    test('tính trên nền các lần trả đã có', () {
      final payments = [payment(amount: 700000)];
      expect(DebtCalc.remainingAfter(d, payments, 300000), 0);
      expect(DebtCalc.remainingAfter(d, payments, 500000), -200000);
      expect(DebtCalc.overpayBy(d, payments, 500000), 200000);
    });

    test('extra = 0 không đổi gì', () {
      expect(
        DebtCalc.remainingAfter(d, const [], 0),
        DebtCalc.remaining(d, const []),
      );
      expect(DebtCalc.overpayBy(d, const [], 0), 0);
    });

    test('khoản đã tất toán: mọi khoản trả thêm đều là dư', () {
      final payments = [payment(amount: 1000000)];
      expect(DebtCalc.overpayBy(d, payments, 50000), 50000);
      expect(DebtCalc.remainingAfter(d, payments, 50000), -50000);
    });

    test('xem trước khi XOÁ chỉ cần lọc danh sách, không cần hàm mới', () {
      // Ghi lại lựa chọn thiết kế: bỏ một Payment khỏi danh sách rồi gọi hàm
      // có sẵn là *lọc*, không phải phép tính tiền — nên nó được phép ở tầng gọi.
      final target = payment(id: 1, amount: 400000);
      final payments = [target, payment(id: 2, amount: 100000)];
      final after = payments.where((p) => p.id != target.id);

      expect(DebtCalc.remaining(d, after), 900000);
      expect(DebtCalc.status(d, after), DebtStatus.partial);
    });
  });
}
