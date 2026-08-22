import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';
import 'package:so_ghi_no/utils/number_format.dart';

import '../support/money_chars.dart';

/// Money boundaries for `debt_entry` — REQ-2, REQ-3, REQ-8, REQ-11.
///
/// The claim the feature makes is narrow and easy to get wrong: writing one debt
/// raises **one** total by **exactly** `principal`. That is trivially true on an
/// empty book and stops being trivial the moment the contact already has a debt
/// being paid off — which is why every case here starts from an existing debt in
/// one of the three states `docs/testing.md` calls out.
///
/// This file sits next to `debt_calc_test.dart` rather than inside it: that file
/// pins the rules of `DebtCalc` itself, this one pins what `debt_entry`'s
/// postconditions depend on. A widget test cannot replace either — it can render
/// a wrong number beautifully.
void main() {
  Debt debt({
    required int id,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    int contactId = 1,
    String date = '2026-08-01',
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: date,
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
    date: '2026-08-10',
    createdAt: 0,
  );

  /// The debt the form would have just written: id 99, nothing paid against it.
  Debt newlyEntered({
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String? dueDate,
  }) => debt(
    id: 99,
    direction: direction,
    principal: principal,
    dueDate: dueDate,
  );

  group(
    'tổng tăng ĐÚNG BẰNG principal khi đối tác đã trả MỘT PHẦN (BR-14, BR-22)',
    () {
      // 1.000.000 vay cũ, đã trả 300.000 -> còn 700.000.
      final existing = debt(id: 1, principal: 1000000);
      final payments = [payment(id: 1, debtId: 1, amount: 300000)];

      test('phải thu: 700.000 + 500.000 mới = 1.200.000, không phải 1.500.000', () {
        final before = DebtCalc.totalReceivable([existing], payments);
        expect(before, 700000);

        final after = DebtCalc.totalReceivable([
          existing,
          newlyEntered(principal: 500000),
        ], payments);

        // Đúng bằng principal, không phải bằng gốc của khoản cũ: nếu code lỡ cộng
        // `principal` thay cho `remaining` của khoản đang trả dở, chênh lệch này
        // là chỗ duy nhất lộ ra.
        expect(after - before, 500000);
        expect(after, 1200000);
        expect(formatMoney(after), money('1.200.000'));
      });

      test('phải trả không đổi khi khoản mới là chiều cho vay (REQ-2)', () {
        final before = DebtCalc.totalPayable([existing], payments);
        final after = DebtCalc.totalPayable([
          existing,
          newlyEntered(principal: 500000),
        ], payments);

        expect(before, 0);
        expect(after, 0);
      });
    },
  );

  group(
    'tổng tăng ĐÚNG BẰNG principal khi khoản cũ trả ĐÚNG BẰNG số còn lại (BR-18, BR-22)',
    () {
      // Đã tất toán: điều kiện phải là `paid >= principal`, không phải `>`.
      final existing = debt(id: 1, principal: 1000000);
      final payments = [payment(id: 1, debtId: 1, amount: 1000000)];

      test('khoản đã tất toán đóng góp 0, tổng mới đúng bằng principal', () {
        expect(DebtCalc.status(existing, payments), DebtStatus.settled);
        expect(DebtCalc.totalReceivable([existing], payments), 0);

        final after = DebtCalc.totalReceivable([
          existing,
          newlyEntered(principal: 2000000),
        ], payments);

        expect(after, 2000000);
        expect(formatMoney(after), money('2.000.000'));
      });
    },
  );

  group('tổng tăng ĐÚNG BẰNG principal khi khoản cũ TRẢ DƯ (BR-15, BR-22)', () {
    // Trả 1.200.000 cho khoản 1.000.000 -> remaining = −200.000.
    final existing = debt(id: 1, principal: 1000000);
    final payments = [payment(id: 1, debtId: 1, amount: 1200000)];

    test('remaining ÂM, không bị kẹp về 0', () {
      expect(DebtCalc.remaining(existing, payments), -200000);
      expect(
        formatMoney(DebtCalc.remaining(existing, payments)),
        minusMoney('200.000'),
      );
    });

    test('khoản trả dư KHÔNG trừ vào tổng của khoản mới', () {
      // Số âm của một khoản là chuyện của khoản đó, không phải khoản giảm trừ
      // những gì người khác đang nợ. Nếu `_sumRemaining` cộng cả số âm, con số
      // này ra 800.000 và trông hoàn toàn hợp lý.
      final after = DebtCalc.totalReceivable([
        existing,
        newlyEntered(principal: 1000000),
      ], payments);

      expect(after, 1000000);
      expect(formatMoney(after), money('1.000.000'));
    });
  });

  group('hai chiều không lẫn vào nhau (BR-03, BR-07, BR-21)', () {
    test('ghi chiều lend chỉ tăng phải thu (REQ-2)', () {
      final payments = <Payment>[];
      final book = [
        debt(id: 1, direction: DebtDirection.borrow, principal: 400000),
      ];

      final receivableBefore = DebtCalc.totalReceivable(book, payments);
      final payableBefore = DebtCalc.totalPayable(book, payments);

      final after = [...book, newlyEntered(principal: 1000000)];

      expect(
        DebtCalc.totalReceivable(after, payments) - receivableBefore,
        1000000,
      );
      expect(DebtCalc.totalPayable(after, payments) - payableBefore, 0);
    });

    test('ghi chiều borrow chỉ tăng phải trả (REQ-3)', () {
      final payments = <Payment>[];
      final book = [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
      ];

      final receivableBefore = DebtCalc.totalReceivable(book, payments);
      final payableBefore = DebtCalc.totalPayable(book, payments);

      final after = [
        ...book,
        newlyEntered(direction: DebtDirection.borrow, principal: 1000000),
      ];

      expect(DebtCalc.totalPayable(after, payments) - payableBefore, 1000000);
      expect(DebtCalc.totalReceivable(after, payments) - receivableBefore, 0);
    });

    test(
      'AC-DEBT-01-06: A đang nợ 1.000.000, ghi thêm đi vay 400.000 -> số dư 600.000 phải thu',
      () {
        // Hai khoản đều còn sống, không khoản nào bị bù trừ ở tầng dữ liệu
        // (`BR-21`); chỉ số dư HIỂN THỊ là phần bù trừ.
        final book = [
          debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
          debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
        ];

        expect(DebtCalc.status(book[0], const []), DebtStatus.open);
        expect(DebtCalc.status(book[1], const []), DebtStatus.open);

        final balance = DebtCalc.contactBalance(1, book, const []);
        expect(balance, 600000);
        // Dấu dương = phải thu, và nó phải đọc được như vậy chứ không chỉ là màu.
        expect(formatSignedMoney(balance), plusMoney('600.000'));
      },
    );
  });

  group(
    'khoản vừa ghi: open, và không hạn thì không bao giờ quá hạn (BR-18, BR-11)',
    () {
      final today = DateTime(2026, 8, 22);

      test('chưa có payment nào -> open (BR-18)', () {
        expect(DebtCalc.status(newlyEntered(), const []), DebtStatus.open);
        expect(DebtCalc.remaining(newlyEntered(), const []), 1000000);
      });

      test('dueDate == null -> isOverdue false, nửa sau của AC-DEBT-01-05', () {
        final d = newlyEntered();
        expect(d.dueDate, isNull);
        expect(DebtCalc.isOverdue(d, const [], today), isFalse);
        expect(DebtCalc.overdueCount([d], const [], today), 0);
      });

      test(
        'hạn trả trong quá khứ -> quá hạn ngay khi vừa tạo, EC-05 là hợp lệ',
        () {
          // `AF-02` ghi bù sổ cũ: hạn đã qua là dữ liệu thật, không phải lỗi nhập.
          final d = newlyEntered(dueDate: '2026-08-01');
          expect(DebtCalc.isOverdue(d, const [], today), isTrue);
        },
      );

      test('hạn trả ĐÚNG HÔM NAY -> chưa quá hạn (BR-20)', () {
        final d = newlyEntered(dueDate: '2026-08-22');
        expect(DebtCalc.isOverdue(d, const [], today), isFalse);
      });
    },
  );
}
