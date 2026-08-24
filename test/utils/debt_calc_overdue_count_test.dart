import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// `overdueCount` delegates to `isOverdue`, so these tests are really about one
/// thing: that the count can't drift from the per-row badge. Every boundary
/// `isOverdue` has is re-asserted through the counter, because a count is where
/// an off-by-one hides best — it looks like a plausible number either way.
void main() {
  final today = DateTime(2026, 8, 22);

  Debt debt({
    int id = 1,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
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

  Payment payment({int id = 1, int debtId = 1, required int amount}) => Payment(
    id: id,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 0,
  );

  test('sổ trống -> 0', () {
    expect(DebtCalc.overdueCount(const [], const [], today), 0);
  });

  test('không có hạn trả thì không bao giờ đếm (BR-11)', () {
    final debts = [debt(id: 1), debt(id: 2), debt(id: 3)];
    expect(DebtCalc.overdueCount(debts, const [], today), 0);
  });

  test('đến hạn ĐÚNG HÔM NAY chưa đếm (BR-20)', () {
    expect(
      DebtCalc.overdueCount([debt(dueDate: '2026-08-22')], const [], today),
      0,
    );
  });

  test('đến hạn HÔM QUA thì đếm', () {
    expect(
      DebtCalc.overdueCount([debt(dueDate: '2026-08-21')], const [], today),
      1,
    );
  });

  test('trả một phần mà quá hạn VẪN đếm (BR-19)', () {
    final debts = [debt(principal: 1000000, dueDate: '2026-08-01')];
    expect(DebtCalc.overdueCount(debts, [payment(amount: 400000)], today), 1);
  });

  test('trả ĐÚNG BẰNG số còn lại thì thoát khỏi đếm', () {
    final debts = [debt(principal: 1000000, dueDate: '2026-08-01')];
    expect(DebtCalc.overdueCount(debts, [payment(amount: 1000000)], today), 0);
  });

  test('TRẢ DƯ cũng thoát khỏi đếm (BR-15, BR-16)', () {
    final debts = [debt(principal: 1000000, dueDate: '2026-08-01')];
    expect(DebtCalc.overdueCount(debts, [payment(amount: 1200000)], today), 0);
  });

  test('đếm CẢ HAI chiều, không chỉ phải thu (BR-03)', () {
    // Thiếu một chiều ở đây là kiểu bug im lặng nhất: con số vẫn hợp lý, chỉ là
    // các khoản mình đang nợ quá hạn không bao giờ được cảnh báo.
    final debts = [
      debt(id: 1, direction: DebtDirection.lend, dueDate: '2026-08-01'),
      debt(id: 2, direction: DebtDirection.borrow, dueDate: '2026-08-05'),
    ];
    expect(DebtCalc.overdueCount(debts, const [], today), 2);
  });

  test('đếm đúng khi trộn nhiều trạng thái', () {
    final debts = [
      debt(id: 1, dueDate: '2026-08-01'), // quá hạn, chưa trả
      debt(id: 2, dueDate: '2026-08-22'), // đến hạn hôm nay -> không
      debt(id: 3, dueDate: null), // không hạn -> không
      debt(
        id: 4,
        dueDate: '2026-08-10',
        principal: 500000,
      ), // tất toán -> không
      debt(
        id: 5,
        direction: DebtDirection.borrow,
        dueDate: '2026-07-01',
      ), // quá hạn chiều borrow
    ];
    final payments = [payment(id: 1, debtId: 4, amount: 500000)];
    expect(DebtCalc.overdueCount(debts, payments, today), 2);
  });

  test('payment của khoản KHÁC không cứu khoản đang quá hạn', () {
    // Nếu `paid` không lọc theo `debtId` thì một lần trả lớn ở khoản khác sẽ
    // làm khoản này trông như đã tất toán và biến mất khỏi cảnh báo.
    final debts = [debt(id: 1, principal: 1000000, dueDate: '2026-08-01')];
    final payments = [payment(id: 1, debtId: 99, amount: 5000000)];
    expect(DebtCalc.overdueCount(debts, payments, today), 1);
  });

  test('giờ trong ngày không đổi kết quả (BR-20)', () {
    final debts = [debt(dueDate: '2026-08-22')];
    for (final hour in [0, 12, 23]) {
      expect(
        DebtCalc.overdueCount(debts, const [], DateTime(2026, 8, 22, hour, 59)),
        0,
        reason: 'hour=$hour',
      );
    }
  });

  test('khớp với isOverdue trên từng khoản — không có luật thứ hai', () {
    final debts = [
      debt(id: 1, dueDate: '2026-08-01'),
      debt(id: 2, dueDate: '2026-08-22'),
      debt(id: 3, dueDate: null),
      debt(id: 4, direction: DebtDirection.borrow, dueDate: '2026-08-20'),
    ];
    final payments = [payment(id: 1, debtId: 1, amount: 100000)];

    final byHand = debts
        .where((d) => DebtCalc.isOverdue(d, payments, today))
        .length;
    expect(DebtCalc.overdueCount(debts, payments, today), byHand);
  });
}
