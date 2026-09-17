import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// The rules under test are in `docs/business_specs/BR-registry.md`. Each group
/// below names the `BR-*` it pins down, so a failing test points straight at the
/// business rule it broke rather than at an anonymous arithmetic bug.
void main() {
  Debt debt({
    int id = 1,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String date = '2026-08-01',
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: date,
    dueDate: dueDate,
    createdAt: 0,
  );

  Payment payment({int id = 1, int debtId = 1, int amount = 0}) => Payment(
    id: id,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 0,
  );

  group('paid — chỉ cộng payment của đúng khoản nợ đó', () {
    test('bỏ qua payment của khoản nợ khác', () {
      final d = debt(id: 1);
      final payments = [
        payment(id: 1, debtId: 1, amount: 300000),
        payment(id: 2, debtId: 2, amount: 999999), // khoản khác
      ];
      expect(DebtCalc.paid(d, payments), 300000);
    });

    test('không có payment nào thì bằng 0', () {
      expect(DebtCalc.paid(debt(), const []), 0);
    });
  });

  group('remaining & status — BR-18', () {
    test('chưa trả gì -> open, còn nguyên gốc', () {
      final d = debt(principal: 1000000);
      expect(DebtCalc.remaining(d, const []), 1000000);
      expect(DebtCalc.status(d, const []), DebtStatus.open);
    });

    test('trả một phần -> partial (BR-14)', () {
      final d = debt(principal: 1000000);
      final payments = [payment(amount: 300000)];
      expect(DebtCalc.remaining(d, payments), 700000);
      expect(DebtCalc.status(d, payments), DebtStatus.partial);
    });

    test('trả ĐÚNG BẰNG số còn lại -> settled, remaining đúng 0', () {
      // Ranh giới hay sai nhất: điều kiện phải là "đã trả >= gốc", không phải
      // "> gốc". Sai một dấu ở đây thì khoản đã trả xong vẫn hiện là còn nợ.
      final d = debt(principal: 1000000);
      final payments = [
        payment(id: 1, amount: 700000),
        payment(id: 2, amount: 300000),
      ];
      expect(DebtCalc.remaining(d, payments), 0);
      expect(DebtCalc.status(d, payments), DebtStatus.settled);
    });

    test('nhiều lần trả nhỏ cộng lại không lệch đồng nào (BR-01)', () {
      // Lý do tiền là int: 10 lần 100k phải ra đúng 0, không ra 1e-10.
      final d = debt(principal: 1000000);
      final payments = [
        for (var i = 0; i < 10; i++) payment(id: i, amount: 100000),
      ];
      expect(DebtCalc.remaining(d, payments), 0);
      expect(DebtCalc.status(d, payments), DebtStatus.settled);
    });

    test('TRẢ DƯ -> settled và remaining ÂM, không bị kẹp về 0 (BR-15)', () {
      // Kẹp về 0 là làm mất tiền của người dùng một cách im lặng.
      final d = debt(principal: 1000000);
      final payments = [payment(amount: 1200000)];
      expect(DebtCalc.remaining(d, payments), -200000);
      expect(DebtCalc.status(d, payments), DebtStatus.settled);
    });

    test('status không phụ thuộc chiều nợ (BR-03)', () {
      final payments = [payment(amount: 300000)];
      for (final direction in DebtDirection.values) {
        final d = debt(direction: direction, principal: 1000000);
        expect(DebtCalc.remaining(d, payments), 700000, reason: '$direction');
        expect(
          DebtCalc.status(d, payments),
          DebtStatus.partial,
          reason: '$direction',
        );
      }
    });
  });

  group('isOverdue — BR-11, BR-16, BR-20', () {
    final today = DateTime(2026, 8, 22);

    test('không có hạn trả thì không bao giờ quá hạn (BR-11)', () {
      expect(DebtCalc.isOverdue(debt(dueDate: null), const [], today), isFalse);
    });

    test('đến hạn ĐÚNG HÔM NAY thì CHƯA quá hạn (BR-20)', () {
      final d = debt(dueDate: '2026-08-22');
      expect(DebtCalc.isOverdue(d, const [], today), isFalse);
      expect(DebtCalc.daysOverdue(d, const [], today), 0);
    });

    test('hạn hôm qua thì quá hạn 1 ngày', () {
      final d = debt(dueDate: '2026-08-21');
      expect(DebtCalc.isOverdue(d, const [], today), isTrue);
      expect(DebtCalc.daysOverdue(d, const [], today), 1);
    });

    test('giờ trong ngày không ảnh hưởng kết quả (BR-20)', () {
      // So sánh phải theo NGÀY. Nếu dùng DateTime.now() nguyên vẹn, cùng một
      // khoản nợ sẽ cho hai kết quả khác nhau tuỳ người dùng mở app lúc mấy giờ.
      final d = debt(dueDate: '2026-08-22');
      expect(
        DebtCalc.isOverdue(d, const [], DateTime(2026, 8, 22, 0, 1)),
        isFalse,
      );
      expect(
        DebtCalc.isOverdue(d, const [], DateTime(2026, 8, 22, 23, 59)),
        isFalse,
      );
    });

    test('đã tất toán thì thoát cảnh báo hạn, kể cả khi trả muộn (BR-16)', () {
      final d = debt(principal: 1000000, dueDate: '2026-08-01');
      final payments = [payment(amount: 1000000)];
      expect(DebtCalc.isOverdue(d, payments, today), isFalse);
    });

    test('trả dư cũng thoát cảnh báo hạn', () {
      final d = debt(principal: 1000000, dueDate: '2026-08-01');
      expect(DebtCalc.isOverdue(d, [payment(amount: 1500000)], today), isFalse);
    });

    test('trả một phần mà quá hạn thì VẪN quá hạn (BR-19)', () {
      final d = debt(principal: 1000000, dueDate: '2026-08-01');
      expect(DebtCalc.isOverdue(d, [payment(amount: 400000)], today), isTrue);
    });
  });

  group('tổng phải thu / phải trả — BR-22', () {
    test('tách đúng hai chiều', () {
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 3000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 1000000),
      ];
      expect(DebtCalc.totalReceivable(debts, const []), 3000000);
      expect(DebtCalc.totalPayable(debts, const []), 1000000);
      expect(DebtCalc.netBalance(debts, const []), 2000000);
    });

    test('khoản đã tất toán không đóng góp vào tổng (BR-22)', () {
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        debt(id: 2, direction: DebtDirection.lend, principal: 500000),
      ];
      final payments = [payment(id: 1, debtId: 1, amount: 1000000)];
      expect(DebtCalc.totalReceivable(debts, payments), 500000);
    });

    test('khoản TRẢ DƯ không kéo tổng của khoản khác xuống (BR-22)', () {
      // Đây là ranh giới hay bị làm sai nhất ở màn hình tổng quan: remaining âm
      // của một khoản là chuyện riêng của nó, không phải khoản giảm nợ chung.
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        debt(id: 2, direction: DebtDirection.lend, principal: 500000),
      ];
      final payments = [payment(id: 1, debtId: 1, amount: 1200000)];
      expect(DebtCalc.totalReceivable(debts, payments), 500000);
    });

    test('net âm khi người dùng nợ nhiều hơn', () {
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 3000000),
      ];
      expect(DebtCalc.netBalance(debts, const []), -2000000);
    });

    test('sổ trống -> tất cả bằng 0', () {
      expect(DebtCalc.totalReceivable(const [], const []), 0);
      expect(DebtCalc.totalPayable(const [], const []), 0);
      expect(DebtCalc.netBalance(const [], const []), 0);
    });
  });

  group('contactBalance — BR-21', () {
    test('bù trừ hai chiều CỦA CÙNG một người', () {
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
      ];
      expect(DebtCalc.contactBalance(1, debts, const []), 600000);
    });

    test('bù trừ vừa khít ra 0 nhưng hai khoản VẪN còn sống (BR-21)', () {
      // Số dư 0 ở đây khác hẳn "không nợ gì": hai khoản 5 triệu vẫn tồn tại,
      // và đó là lý do màn hình phải nói rõ đây là bù trừ.
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 5000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 5000000),
      ];
      expect(DebtCalc.contactBalance(1, debts, const []), 0);
      expect(DebtCalc.status(debts[0], const []), DebtStatus.open);
      expect(DebtCalc.status(debts[1], const []), DebtStatus.open);
    });

    test('không tính khoản nợ của người khác', () {
      final debts = [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        Debt(
          id: 2,
          contactId: 99,
          direction: DebtDirection.lend,
          principal: 7000000,
          date: '2026-08-01',
          createdAt: 0,
        ),
      ];
      expect(DebtCalc.contactBalance(1, debts, const []), 1000000);
    });
  });

  // ---------------------------------------------------------------------------
  // BF-PAY-02 — tất toán nhiều khoản cùng lúc
  // ---------------------------------------------------------------------------

  group('tất toán hàng loạt — amount = remaining (BF-PAY-02)', () {
    test('khoản đã trả một phần: payment bằng remaining -> settled, còn 0', () {
      // AC-PAY-02-02. Đây là phép tính mà cả tính năng dựa vào: số ghi vào
      // payment là `remaining` TẠI THỜI ĐIỂM đó, không phải `principal` —
      // dùng nhầm principal ở đây là trả 1.000.000 cho khoản chỉ còn nợ
      // 600.000, và người dùng mất 400.000 mà không có lỗi nào báo.
      final d = debt(principal: 1000000);
      final before = [payment(id: 1, amount: 400000)];

      final owed = DebtCalc.remaining(d, before);
      expect(owed, 600000);
      expect(DebtCalc.status(d, before), DebtStatus.partial);

      final after = [...before, payment(id: 2, amount: owed)];
      expect(DebtCalc.remaining(d, after), 0);
      expect(DebtCalc.status(d, after), DebtStatus.settled);
    });

    test('khoản chưa trả gì: payment bằng remaining = nguyên gốc', () {
      final d = debt(principal: 750000);
      final owed = DebtCalc.remaining(d, const []);
      expect(owed, 750000);

      final after = [payment(amount: owed)];
      expect(DebtCalc.remaining(d, after), 0);
      expect(DebtCalc.status(d, after), DebtStatus.settled);
    });

    test('mỗi khoản lấy remaining của riêng nó, không dùng chung', () {
      // AC-PAY-02-04. Ba khoản, ba số khác nhau — một payment "trải" trên
      // nhiều khoản sẽ hiện ra ở đây thành cùng một số cho cả ba.
      final a = debt(id: 1, principal: 300000);
      final b = debt(id: 2, principal: 500000);
      final c = debt(id: 3, principal: 200000);
      final paid = [payment(id: 9, debtId: 2, amount: 100000)];

      expect(DebtCalc.remaining(a, paid), 300000);
      expect(DebtCalc.remaining(b, paid), 400000);
      expect(DebtCalc.remaining(c, paid), 200000);
    });

    test('tổng tạm tính bỏ qua khoản đã tất toán (AC-PAY-02-05, BR-22)', () {
      final open = debt(id: 1, principal: 1000000);
      final done = debt(id: 2, principal: 800000);
      final paid = [
        payment(id: 1, debtId: 1, amount: 600000),
        payment(id: 2, debtId: 2, amount: 800000),
      ];

      // Khoản đã tất toán đóng góp 0, nên tổng đúng bằng phần còn nợ.
      expect(DebtCalc.totalReceivable([open, done], paid), 400000);
      expect(DebtCalc.status(done, paid), DebtStatus.settled);
    });

    test('hai chiều: tổng tách ra chứ không cộng dồn (BR-21)', () {
      // Vì sao dialog xác nhận hiện HAI figure chứ không một số net: net = 0
      // ở đây không có nghĩa là không có gì để tất toán — vẫn là 2 khoản.
      final chosen = [
        debt(id: 1, direction: DebtDirection.lend, principal: 300000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 300000),
      ];

      expect(DebtCalc.totalReceivable(chosen, const []), 300000);
      expect(DebtCalc.totalPayable(chosen, const []), 300000);
      expect(DebtCalc.netBalance(chosen, const []), 0);
    });

    test('khoản trả dư không đóng góp vào tổng (EC-02, BR-15)', () {
      final d = debt(principal: 500000);
      final over = [payment(amount: 700000)];

      // remaining âm là sự thật của riêng khoản đó, không được kẹp về 0...
      expect(DebtCalc.remaining(d, over), -200000);
      // ...và cũng không được trừ vào tổng của những khoản khác.
      expect(DebtCalc.totalReceivable([d], over), 0);
    });
  });

  // ---------------------------------------------------------------------------
  // BF-DEBT-05 — xoá nhiều khoản đã xong
  // ---------------------------------------------------------------------------

  /// Gốc theo chiều — thứ hộp xác nhận xoá in ra (`BR-50`, `AC-DEBT-05-05`).
  ///
  /// Trong 5 ca biên bắt buộc của `docs/testing.md`, chỉ ca **hai chiều** áp dụng
  /// cho hàm này. Ba ca trả một phần / trả đúng bằng / trả dư không áp dụng **về
  /// cấu trúc**: hàm không nhận `payments`, gốc là lịch sử và không đổi theo lần
  /// trả. Ca khoản 0 đồng không tồn tại (`BR-02` + `CHECK (principal > 0)`). Ca đến
  /// hạn hôm nay không áp dụng — không có ngày nào ở đây. Ba ca trả **được** phủ ở
  /// `test/features/delete_settled/delete_settled_plan_test.dart`, qua `isDone` —
  /// chỗ thực sự quyết khoản nào bị xoá.
  group(
    'principalByDirection — hai chiều không cộng, không trừ (BR-21, BR-50)',
    () {
      test(
        'hai chiều tách riêng: không có 1.400.000 hay 600.000 (AC-DEBT-05-05)',
        () {
          final totals = DebtCalc.principalByDirection([
            debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
            debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
          ]);

          expect(totals.lend, 1000000);
          expect(totals.borrow, 400000);
          // Hai con số sai mà một phép gộp sẽ sinh ra — không cái nào được xuất hiện.
          expect([totals.lend, totals.borrow], isNot(contains(1400000)));
          expect([totals.lend, totals.borrow], isNot(contains(600000)));
        },
      );

      test('chỉ cho vay: phía vay bằng 0', () {
        final totals = DebtCalc.principalByDirection([
          debt(id: 1, direction: DebtDirection.lend, principal: 250000),
        ]);
        expect(totals, (lend: 250000, borrow: 0));
      });

      test('chỉ đi vay: phía cho vay bằng 0 — không bị dồn sang lend', () {
        final totals = DebtCalc.principalByDirection([
          debt(id: 1, direction: DebtDirection.borrow, principal: 700000),
        ]);
        expect(totals, (lend: 0, borrow: 700000));
      });

      test('nhiều khoản cùng chiều cộng đúng, kiểu int', () {
        final totals = DebtCalc.principalByDirection([
          debt(id: 1, direction: DebtDirection.lend, principal: 300000),
          debt(id: 2, direction: DebtDirection.lend, principal: 450000),
          debt(id: 3, direction: DebtDirection.borrow, principal: 120000),
          debt(id: 4, direction: DebtDirection.borrow, principal: 80000),
        ]);
        expect(totals, (lend: 750000, borrow: 200000));
        expect(totals.lend, isA<int>());
      });

      test('rỗng: cả hai bằng 0', () {
        expect(DebtCalc.principalByDirection(const []), (lend: 0, borrow: 0));
      });
    },
  );
}
