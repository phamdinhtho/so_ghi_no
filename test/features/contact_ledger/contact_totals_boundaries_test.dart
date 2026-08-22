import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// Các ranh giới tiền của `DebtCalc.contactTotals` mà
/// `test/utils/debt_calc_figures_test.dart` (đã có, thuộc lát cắt khác) chưa
/// ghim: trả một phần · trả **đúng bằng** · **trả dư** · khoản **0 đồng** · cả
/// hai chiều của cùng một người.
///
/// Đặt ở đây thay vì thêm vào `test/utils/` vì lát cắt này không sở hữu thư mục
/// đó. Nội dung vẫn là unit test thuần trên `debt_calc.dart` — một widget test
/// xanh không thay được nó: widget vẫn có thể hiển thị rất đẹp một con số sai.
void main() {
  Debt debt({
    required int id,
    int contactId = 1,
    DebtDirection direction = DebtDirection.lend,
    required int principal,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    createdAt: 0,
  );

  Payment payment({required int debtId, required int amount}) => Payment(
    id: debtId,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 0,
  );

  test('trả một phần: tổng giảm đúng phần đã trả (BR-14)', () {
    final totals = DebtCalc.contactTotals(
      1,
      [debt(id: 1, principal: 1000000)],
      [payment(debtId: 1, amount: 400000)],
    );
    expect(totals.receivable, 600000);
    expect(totals.net, 600000);
  });

  test('trả ĐÚNG BẰNG số còn lại: không còn đóng góp vào tổng (BR-22)', () {
    final totals = DebtCalc.contactTotals(
      1,
      [debt(id: 1, principal: 1000000)],
      [payment(debtId: 1, amount: 1000000)],
    );
    expect(totals.receivable, 0);
    expect(totals.net, 0);
  });

  test('TRẢ DƯ không kéo tổng của đối tác xuống (BR-22, AC-OVW-02-07)', () {
    // Số âm của một khoản đã trả dư là sự thật về **khoản đó**, không phải một
    // khoản giảm trừ cho những gì người khác còn nợ. Nửa còn lại của cùng tiêu
    // chí — chi tiết khoản vẫn hiện −200.000 đ — được ghim ở
    // `debt_detail_screen_test.dart`.
    final totals = DebtCalc.contactTotals(
      1,
      [debt(id: 1, principal: 1000000), debt(id: 2, principal: 500000)],
      [payment(debtId: 1, amount: 1200000)],
    );
    expect(totals.receivable, 500000);
    expect(totals.net, 500000);
  });

  test('khoản 0 đồng: settled ngay, không vào tổng nào', () {
    final totals = DebtCalc.contactTotals(1, [
      debt(id: 1, principal: 0),
    ], const []);
    expect(totals.receivable, 0);
    expect(totals.payable, 0);
    expect(totals.net, 0);
  });

  test('cả hai chiều của CÙNG một người, mỗi chiều trả một phần (BR-03)', () {
    final debts = [
      debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
      debt(id: 2, direction: DebtDirection.borrow, principal: 800000),
    ];
    final payments = [
      payment(debtId: 1, amount: 200000),
      payment(debtId: 2, amount: 300000),
    ];

    final totals = DebtCalc.contactTotals(1, debts, payments);
    expect(totals.receivable, 800000);
    expect(totals.payable, 500000);
    expect(totals.net, 300000);
    // Không được có hai công thức cho cùng một con số.
    expect(totals.net, DebtCalc.contactBalance(1, debts, payments));
  });
}
