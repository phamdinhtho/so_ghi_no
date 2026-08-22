import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// The money boundaries `payment_entry` adds, and **only** those.
///
/// `tasks.md` T11 asked for these as an extension of `test/utils/
/// debt_calc_test.dart`. They live here instead because this session does not
/// own `test/utils/**`; the precedent is
/// `test/features/debt_edit/principal_change_status_test.dart`, which is also a
/// pure `DebtCalc` test sitting in the folder of the feature whose rules it
/// pins. Nothing here duplicates what is already green:
///
/// - `debt_calc_test.dart` already covers partial / exactly-equal / overpaid
///   remaining, 10×100k landing on 0, both directions for `status`, and an
///   overpaid **lend** debt not dragging `totalReceivable` down.
/// - `debt_calc_figures_test.dart` already covers `remainingAfter` / `overpayBy`
///   at the partial, exact and overpaid marks.
///
/// What was missing, and is here:
///
/// 1. an `extra` larger than the whole principal (`AF-01` taken to its limit);
/// 2. overpayment on the **borrow** side — `totalPayable`, `netBalance` and
///    `contactBalance`, not just `totalReceivable` (`BR-22`, `AC-PAY-01-04`);
/// 3. the delete preview: `remaining` + `status` + `isOverdue` over the payment
///    list with one row filtered out (`AC-PAY-01-07`, `EC-07`, REQ-12/12.1).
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

  Payment payment({
    int id = 1,
    int debtId = 1,
    required int amount,
    String date = '2026-08-10',
  }) =>
      Payment(id: id, debtId: debtId, amount: amount, date: date, createdAt: 0);

  group('xem trước trước khi GHI — BR-15', () {
    test('extra lớn hơn cả GỐC: dư ra đúng phần vượt, không kẹp', () {
      // 1.500.000 cho một khoản gốc 1.000.000 chưa trả gì. Đây là mốc mà một
      // `max(0, ...)` đặt sai chỗ sẽ biến thành "còn lại 0 đ" và làm mất
      // 500.000 của người dùng trong im lặng.
      final d = debt(principal: 1000000);

      expect(DebtCalc.remainingAfter(d, const [], 1500000), -500000);
      expect(DebtCalc.overpayBy(d, const [], 1500000), 500000);
    });

    test('trả dư ở chiều BORROW tính y như chiều lend (BR-03)', () {
      // Một Payment không có chiều riêng — nó thừa chiều của khoản nợ cha, nên
      // hai hàm này không được nhìn tới `direction` chút nào.
      final d = debt(direction: DebtDirection.borrow, principal: 1000000);

      expect(DebtCalc.remainingAfter(d, const [], 1200000), -200000);
      expect(DebtCalc.overpayBy(d, const [], 1200000), 200000);
    });
  });

  group('trả dư ở chiều BORROW không kéo tổng của người khác — BR-22', () {
    // `debt_calc_test.dart` đã ghim chiều `lend` (AC-PAY-01-04). Chiều `borrow`
    // đi qua đúng `_sumRemaining` nhưng qua `totalPayable`, và một filter chiều
    // bị viết sai chỉ đổ ở đúng một trong hai.
    final mine = debt(id: 1, contactId: 1, direction: DebtDirection.borrow);
    final other = debt(
      id: 2,
      contactId: 2,
      direction: DebtDirection.borrow,
      principal: 500000,
    );
    final debts = [mine, other];
    final payments = [payment(id: 1, debtId: 1, amount: 1200000)];

    test('tổng phải trả là 500.000, không phải 300.000', () {
      expect(DebtCalc.totalPayable(debts, payments), 500000);
      expect(DebtCalc.totalReceivable(debts, payments), 0);
    });

    test('netBalance chỉ mang khoản còn sống', () {
      expect(DebtCalc.netBalance(debts, payments), -500000);
    });

    test('số dư của người bị trả dư về 0, người kia không đổi', () {
      expect(DebtCalc.contactBalance(1, debts, payments), 0);
      expect(DebtCalc.contactBalance(2, debts, payments), -500000);
    });

    test('bản thân khoản trả dư vẫn giữ số còn lại ÂM (BR-15)', () {
      // Đóng góp 0 vào tổng KHÔNG có nghĩa là remaining bị kẹp về 0 — hai
      // chuyện khác nhau, và đây là chỗ dễ nhầm nhất của BR-22.
      expect(DebtCalc.remaining(mine, payments), -200000);
      expect(DebtCalc.status(mine, payments), DebtStatus.settled);
    });
  });

  group('xem trước trước khi XOÁ một lần trả — EC-07, REQ-12.1', () {
    test('xoá lần trả duy nhất: settled → open, còn lại về đúng GỐC', () {
      // AC-PAY-01-07 nguyên văn.
      final d = debt(principal: 1000000);
      final target = payment(id: 1, amount: 1000000);
      final without = [target].where((p) => p.id != target.id);

      expect(DebtCalc.remaining(d, without), 1000000);
      expect(DebtCalc.status(d, without), DebtStatus.open);
    });

    test('xoá làm khoản nợ QUAY LẠI danh sách quá hạn (EC-07)', () {
      // Hạn 05/08, trả muộn 20/08 nên đã tất toán và đã thoát quá hạn (BR-16).
      // Xoá lần trả đó đưa nó trở lại — đúng, không phải lỗi, nhưng câu xác
      // nhận phải nói trước.
      final d = debt(principal: 1000000, dueDate: '2026-08-05');
      final target = payment(id: 1, amount: 1000000, date: '2026-08-20');
      final all = [target];
      final without = all.where((p) => p.id != target.id);

      expect(DebtCalc.status(d, all), DebtStatus.settled);
      expect(DebtCalc.isOverdue(d, all, today), isFalse);

      expect(DebtCalc.status(d, without), DebtStatus.open);
      expect(DebtCalc.isOverdue(d, without, today), isTrue);
      expect(DebtCalc.daysOverdue(d, without, today), 17);
    });

    test('xoá một trong nhiều lần trả: settled → partial, vẫn quá hạn', () {
      final d = debt(principal: 1000000, dueDate: '2026-08-05');
      final target = payment(id: 2, amount: 400000);
      final all = [payment(id: 1, amount: 600000), target];
      final without = all.where((p) => p.id != target.id);

      expect(DebtCalc.remaining(d, without), 400000);
      expect(DebtCalc.status(d, without), DebtStatus.partial);
      expect(DebtCalc.isOverdue(d, without, today), isTrue);
    });

    test('khoản vẫn TRẢ DƯ sau khi xoá thì không quay về còn nợ', () {
      // Còn lại sau khi xoá là −200.000: câu xác nhận phải nói con số âm đó và
      // KHÔNG được nói "quay về còn nợ".
      final d = debt(principal: 1000000);
      final target = payment(id: 2, amount: 300000);
      final all = [payment(id: 1, amount: 1200000), target];
      final without = all.where((p) => p.id != target.id);

      expect(DebtCalc.remaining(d, without), -200000);
      expect(DebtCalc.status(d, without), DebtStatus.settled);
      expect(DebtCalc.isOverdue(d, without, today), isFalse);
    });

    test('lần trả của khoản nợ KHÁC không lọt vào phép xem trước (BR-13)', () {
      final d = debt(id: 1, principal: 1000000);
      final target = payment(id: 1, debtId: 1, amount: 400000);
      final all = [target, payment(id: 2, debtId: 99, amount: 900000)];
      final without = all.where((p) => p.id != target.id);

      expect(DebtCalc.remaining(d, without), 1000000);
      expect(DebtCalc.status(d, without), DebtStatus.open);
    });
  });
}
