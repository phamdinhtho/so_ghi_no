import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// **Sửa số gốc đổi trạng thái** — the state transitions `BF-DEBT-02` creates,
/// pinned directly on `DebtCalc` rather than through a widget.
///
/// A green widget test does not substitute for this one: a screen can render a
/// wrong number beautifully. What the edit flow actually does to a debt is
/// `copyWith(principal:)` followed by a recomputation — no derived value is ever
/// written (`BR-18`), so these functions *are* the feature's behaviour.
///
/// **Nothing here is duplicated from `test/utils/`.** The partial /
/// exactly-equal / overpaid / both-directions / due-today boundaries are already
/// covered in `test/utils/debt_calc_test.dart` and
/// `test/utils/debt_calc_figures_test.dart`, driven by *payments* changing. This
/// file drives the other input — the **principal** changing under a fixed set of
/// payments — which is the input only this feature can move and which no
/// existing test touches.
///
/// It lives in `test/features/debt_edit/` rather than extending
/// `test/utils/debt_calc_test.dart` as `tasks.md` T9 asked, because
/// `test/utils/` belongs to another slice in this session. See the Session Log.
void main() {
  final today = DateTime(2026, 8, 22);

  Debt debtOf({
    required DebtDirection direction,
    required int principal,
    String? dueDate,
  }) => Debt(
    id: 1,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: '2026-06-01',
    dueDate: dueDate,
    createdAt: 0,
  );

  /// One payment against debt 1, plus one against a different debt that must
  /// never be counted.
  List<Payment> paymentsOf(int amount) => [
    Payment(id: 1, debtId: 1, amount: amount, date: '2026-07-01', createdAt: 0),
    Payment(id: 2, debtId: 2, amount: 999999, date: '2026-07-01', createdAt: 0),
  ];

  group('tăng gốc trên khoản ĐÃ TẤT TOÁN -> trả một phần (AC-DEBT-02-08)', () {
    for (final direction in DebtDirection.values) {
      test('${direction.name}: settled -> partial (BR-18)', () {
        final settled = debtOf(direction: direction, principal: 500000);
        final paid = paymentsOf(500000);
        // Điểm khởi đầu, để chuyển trạng thái có nghĩa.
        expect(DebtCalc.status(settled, paid), DebtStatus.settled);

        final raised = settled.copyWith(principal: 1200000);

        expect(DebtCalc.status(raised, paid), DebtStatus.partial);
        expect(DebtCalc.remaining(raised, paid), 700000);
        // Số gốc lưu vẫn dương; chiều nợ không nằm ở dấu (BR-03).
        expect(raised.principal, isPositive);
        expect(raised.direction, direction);
      });
    }

    test('lend: quay lại tổng PHẢI THU, không phải phải trả (BR-22)', () {
      final settled = debtOf(direction: DebtDirection.lend, principal: 500000);
      final paid = paymentsOf(500000);
      expect(DebtCalc.totalReceivable([settled], paid), 0);

      final raised = [settled.copyWith(principal: 1200000)];

      expect(DebtCalc.totalReceivable(raised, paid), 700000);
      expect(DebtCalc.totalPayable(raised, paid), 0);
    });

    test('borrow: quay lại tổng PHẢI TRẢ, không phải phải thu (BR-22)', () {
      final settled = debtOf(
        direction: DebtDirection.borrow,
        principal: 500000,
      );
      final paid = paymentsOf(500000);
      expect(DebtCalc.totalPayable([settled], paid), 0);

      final raised = [settled.copyWith(principal: 1200000)];

      expect(DebtCalc.totalPayable(raised, paid), 700000);
      expect(DebtCalc.totalReceivable(raised, paid), 0);
    });
  });

  group('tăng gốc trên khoản TRẢ MỘT PHẦN -> vẫn trả một phần', () {
    test('gốc 1tr đã trả 300k -> gốc 2tr thì còn 1.7tr (AC-DEBT-02-01)', () {
      final debt = debtOf(direction: DebtDirection.lend, principal: 1000000);
      final paid = paymentsOf(300000);

      final raised = debt.copyWith(principal: 2000000);

      expect(DebtCalc.remaining(raised, paid), 1700000);
      expect(DebtCalc.status(raised, paid), DebtStatus.partial);
    });

    test('borrow cũng vậy — trạng thái không phụ thuộc chiều', () {
      final debt = debtOf(direction: DebtDirection.borrow, principal: 1000000);
      final paid = paymentsOf(300000);

      final raised = debt.copyWith(principal: 2000000);

      expect(DebtCalc.remaining(raised, paid), 1700000);
      expect(DebtCalc.status(raised, paid), DebtStatus.partial);
      expect(DebtCalc.totalPayable([raised], paid), 1700000);
    });
  });

  group('hạ gốc DƯỚI tổng đã trả -> tất toán, còn lại ÂM (AC-DEBT-02-03)', () {
    for (final direction in DebtDirection.values) {
      test('${direction.name}: gốc 1tr đã trả 800k -> 500k = −300k (BR-15)', () {
        final debt = debtOf(direction: direction, principal: 1000000);
        final paid = paymentsOf(800000);

        final lowered = debt.copyWith(principal: 500000);

        // KHÔNG kẹp về 0: kẹp là làm mất tiền của người dùng một cách im lặng.
        expect(DebtCalc.remaining(lowered, paid), -300000);
        expect(DebtCalc.status(lowered, paid), DebtStatus.settled);
        // Đúng con số hộp cảnh báo in ra.
        expect(DebtCalc.overpayBy(lowered, paid, 0), 300000);
      });
    }

    test('số âm KHÔNG bị trừ vào tổng của sổ (BR-22, REQ-4.2)', () {
      final lowered = debtOf(
        direction: DebtDirection.lend,
        principal: 1000000,
      ).copyWith(principal: 500000);
      final other = Debt(
        id: 5,
        contactId: 1,
        direction: DebtDirection.lend,
        principal: 1000000,
        date: '2026-06-01',
        createdAt: 0,
      );
      final paid = paymentsOf(800000);

      // Khoản trả dư đóng góp 0, không phải −300.000 — nó không được kéo khoản
      // nợ của người khác xuống.
      expect(DebtCalc.totalReceivable([lowered, other], paid), 1000000);
    });
  });

  group('hạ gốc ĐÚNG BẰNG tổng đã trả -> tất toán, còn lại 0', () {
    for (final direction in DebtDirection.values) {
      test('${direction.name}: điều kiện phải là paid >= principal', () {
        final debt = debtOf(direction: direction, principal: 1000000);
        final paid = paymentsOf(800000);

        final lowered = debt.copyWith(principal: 800000);

        // Đúng 0, không âm — và vẫn là settled: một ký tự (`>` thay vì `>=`)
        // quyết định việc khoản nợ đã trả xong có còn hiện như đang nợ.
        expect(DebtCalc.remaining(lowered, paid), 0);
        expect(DebtCalc.status(lowered, paid), DebtStatus.settled);
        // Không có cảnh báo nào ở mốc này — không có số dư ra.
        expect(DebtCalc.overpayBy(lowered, paid, 0), 0);
      });
    }
  });

  group('sửa hạn trả — vào / ra tập quá hạn', () {
    test('XOÁ hạn trả của khoản đang quá hạn -> không quá hạn (BR-11)', () {
      final overdue = debtOf(
        direction: DebtDirection.lend,
        principal: 1000000,
        dueDate: '2026-08-01',
      );
      final paid = paymentsOf(0);
      expect(DebtCalc.isOverdue(overdue, paid, today), isTrue);

      final cleared = overdue.copyWith(dueDate: null);

      // "Không có hạn" nghĩa là không thể quá hạn (EC-04, AC-DEBT-02-05).
      expect(DebtCalc.isOverdue(cleared, paid, today), isFalse);
      expect(DebtCalc.daysOverdue(cleared, paid, today), 0);
      expect(DebtCalc.overdueCount([cleared], paid, today), 0);
    });

    test('đặt hạn trả vào QUÁ KHỨ -> quá hạn ngay, không cảnh báo (EC-03)', () {
      final noDue = debtOf(direction: DebtDirection.lend, principal: 1000000);
      final paid = paymentsOf(0);
      expect(DebtCalc.isOverdue(noDue, paid, today), isFalse);

      final dated = noDue.copyWith(dueDate: '2026-08-20');

      expect(DebtCalc.isOverdue(dated, paid, today), isTrue);
      expect(DebtCalc.daysOverdue(dated, paid, today), 2);
      expect(DebtCalc.overdueCount([dated], paid, today), 1);
    });

    test('đặt hạn trả vào TƯƠNG LAI -> rời tập quá hạn (AC-DEBT-02-09)', () {
      final overdue = debtOf(
        direction: DebtDirection.lend,
        principal: 1000000,
        dueDate: '2026-08-01',
      );
      final paid = paymentsOf(0);

      final pushed = overdue.copyWith(dueDate: '2026-12-31');

      expect(DebtCalc.isOverdue(pushed, paid, today), isFalse);
      expect(DebtCalc.overdueCount([pushed], paid, today), 0);
    });

    test('hạ gốc thành tất toán cũng đưa khoản ra khỏi quá hạn (BR-16)', () {
      // Hai thay đổi gặp nhau: quá hạn thắng mọi trạng thái khác (BR-19), trừ
      // khi khoản đã tất toán — và sửa số gốc là một cách làm nó tất toán.
      final overdue = debtOf(
        direction: DebtDirection.lend,
        principal: 1000000,
        dueDate: '2026-08-01',
      );
      final paid = paymentsOf(400000);
      expect(DebtCalc.isOverdue(overdue, paid, today), isTrue);

      final lowered = overdue.copyWith(principal: 400000);

      expect(DebtCalc.status(lowered, paid), DebtStatus.settled);
      expect(DebtCalc.isOverdue(lowered, paid, today), isFalse);
    });
  });

  group('những gì sửa số gốc KHÔNG được đổi (REQ-2)', () {
    test(
      'copyWith(principal:) giữ nguyên id / đối tác / chiều / createdAt',
      () {
        const original = Debt(
          id: 7,
          contactId: 3,
          direction: DebtDirection.borrow,
          principal: 1000000,
          date: '2026-06-01',
          dueDate: '2026-09-01',
          note: 'ghi chú cũ',
          createdAt: 1234,
        );

        final edited = original.copyWith(
          principal: 2000000,
          date: '2026-06-02',
          dueDate: null,
          note: null,
        );

        expect(edited.id, 7);
        expect(edited.contactId, 3);
        expect(edited.direction, DebtDirection.borrow);
        expect(edited.createdAt, 1234);
        // Và đúng 4 trường sửa được đã đổi.
        expect(edited.principal, 2000000);
        expect(edited.date, '2026-06-02');
        expect(edited.dueDate, isNull);
        expect(edited.note, isNull);
      },
    );

    test('mọi lần trả của khoản nợ vẫn được tính sau khi sửa gốc', () {
      final debt = debtOf(direction: DebtDirection.lend, principal: 1000000);
      final paid = paymentsOf(300000);

      final edited = debt.copyWith(principal: 2000000);

      // Cùng một tổng đã trả trước và sau khi sửa: sửa gốc không chạm payment.
      expect(DebtCalc.paid(debt, paid), 300000);
      expect(DebtCalc.paid(edited, paid), 300000);
    });
  });
}
