import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// Lãi suất đụng vào **mọi** hàm của `DebtCalc`, nên file này giữ hai lời hứa:
///
/// 1. **Khoản không lãi đi đường cũ, từng bit** (`REQ-8.1`, `AC-DEBT-04-01`).
///    Đây là test hồi quy quan trọng nhất của cả tính năng: nếu nó đỏ thì mọi
///    cuốn sổ đang có bị đổi số chỉ vì app cập nhật.
/// 2. **Khoản có lãi mà quên `today` thì kêu, không trả số sai** — `StateError`
///    thay vì lặng lẽ trả về số gốc. Sót một chỗ gọi sẽ crash trên khoản có lãi,
///    chứ không hiện sai tiền mà không ai thấy.
void main() {
  final today = DateTime(2026, 9, 21);

  const oneP = InterestTerms(
    ratePpm: 10000, // 1%/tháng
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );

  Debt debt({
    int id = 1,
    int contactId = 1,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String date = '2026-08-21',
    String? dueDate,
    InterestTerms? interest,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: date,
    dueDate: dueDate,
    createdAt: id,
    interest: interest,
  );

  var seq = 1;
  Payment pay(int debtId, int amount, {String date = '2026-08-22'}) => Payment(
    id: seq++,
    debtId: debtId,
    amount: amount,
    date: date,
    createdAt: seq,
  );

  group('REQ-8.1 — khoản KHÔNG lãi: cùng kết quả từng bit với công thức cũ', () {
    // Các tình huống mà test cũ coi là biên bắt buộc (docs/testing.md).
    final scenarios = <String, List<int>>{
      'chưa trả': [],
      'trả một phần': [300000],
      'nhiều lần trả': [100000, 200000, 50000],
      'trả ĐÚNG BẰNG': [1000000],
      'trả DƯ': [1000000, 1],
      'trả dư nhiều': [2500000],
    };

    for (final entry in scenarios.entries) {
      test(
        '${entry.key}: remaining/status/isDone không đổi, có hay không có today',
        () {
          final d = debt();
          final payments = [for (final a in entry.value) pay(1, a)];
          final paid = entry.value.fold<int>(0, (a, b) => a + b);

          // Công thức CŨ, viết tay ở đây — không gọi lại DebtCalc.
          final oldRemaining = 1000000 - paid;
          final oldStatus = paid >= 1000000
              ? DebtStatus.settled
              : paid <= 0
              ? DebtStatus.open
              : DebtStatus.partial;

          expect(DebtCalc.remaining(d, payments), oldRemaining);
          expect(DebtCalc.remaining(d, payments, today: today), oldRemaining);
          expect(DebtCalc.status(d, payments), oldStatus);
          expect(DebtCalc.status(d, payments, today: today), oldStatus);
          expect(DebtCalc.isDone(d, payments), oldRemaining == 0);
          expect(DebtCalc.isDone(d, payments, today: today), oldRemaining == 0);
          expect(DebtCalc.remainingAfter(d, payments, 100), oldRemaining - 100);
          expect(
            DebtCalc.overpayBy(d, payments, 2000000),
            oldRemaining - 2000000 < 0 ? 2000000 - oldRemaining : 0,
          );
          expect(DebtCalc.interestOf(d, payments, today), isNull);
        },
      );
    }

    test(
      'figures: mọi trường như trước, trả dư vẫn ÂM và không kẹp (BR-15)',
      () {
        final d = debt(dueDate: '2026-09-01');
        final f = DebtCalc.figures(d, [pay(1, 1200000)], today);

        expect(f.paid, 1200000);
        expect(f.remaining, -200000);
        expect(f.status, DebtStatus.settled);
        expect(
          f.isOverdue,
          isFalse,
          reason: 'đã tất toán thì thoát cảnh báo (BR-16)',
        );
      },
    );

    test('tổng và số dư hai chiều không đổi', () {
      final debts = [
        debt(id: 1, principal: 1000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
        debt(id: 3, principal: 500000), // đã tất toán
        debt(id: 4, principal: 100000), // trả dư
      ];
      final payments = [pay(3, 500000), pay(4, 150000), pay(1, 250000)];

      // 1.000.000 − 250.000 = 750.000 phải thu; 500.000 tất toán và 100.000 trả dư
      // KHÔNG đóng góp, cũng không trừ (BR-22).
      expect(DebtCalc.totalReceivable(debts, payments), 750000);
      expect(DebtCalc.totalPayable(debts, payments), 400000);
      expect(DebtCalc.netBalance(debts, payments), 350000);
      expect(DebtCalc.netBalance(debts, payments, today: today), 350000);
      expect(DebtCalc.contactTotals(1, debts, payments), (
        receivable: 750000,
        payable: 400000,
        net: 350000,
      ));
    });

    test(
      'số tiền 15 chữ số (tối đa ô nhập cho phép) KHÔNG bao giờ ném lỗi khi không lãi',
      () {
        // `Van.maxDong` là 9e14 nhưng ô nhập cho phép 15 chữ số: khoản không lãi
        // không được chạm `Van`, nếu không số này bắt đầu crash sau bản cập nhật.
        final huge = debt(principal: 999999999999999);
        final payments = [pay(1, 1)];

        expect(DebtCalc.remaining(huge, payments), 999999999999998);
        expect(DebtCalc.status(huge, payments), DebtStatus.partial);
        expect(
          DebtCalc.figures(huge, payments, today).remaining,
          999999999999998,
        );
        expect(DebtCalc.totalReceivable([huge], payments), 999999999999998);
      },
    );

    test('isOverdue / daysUntilDue: ranh giới ngày giữ nguyên (BR-20)', () {
      final dueToday = debt(dueDate: '2026-09-21');
      final dueYesterday = debt(dueDate: '2026-09-20');

      expect(DebtCalc.isOverdue(dueToday, const [], today), isFalse);
      expect(DebtCalc.daysUntilDue(dueToday, const [], today), 0);
      expect(DebtCalc.isOverdue(dueYesterday, const [], today), isTrue);
      expect(DebtCalc.daysOverdue(dueYesterday, const [], today), 1);
    });
  });

  group(
    'khoản CÓ lãi mà quên today thì KÊU, không trả số gốc (StateError)',
    () {
      final withInterest = debt(interest: oneP);
      final payments = [pay(1, 100000)];

      test('mọi hàm cần số dư đều ném', () {
        expect(
          () => DebtCalc.remaining(withInterest, payments),
          throwsStateError,
        );
        expect(() => DebtCalc.status(withInterest, payments), throwsStateError);
        expect(() => DebtCalc.isDone(withInterest, payments), throwsStateError);
        expect(
          () => DebtCalc.isContactDone([withInterest], payments),
          throwsStateError,
        );
        expect(
          () => DebtCalc.totalReceivable([withInterest], payments),
          throwsStateError,
        );
        // Đúng chiều mới có số dư để tính: `totalPayable` bỏ qua khoản `lend`
        // TRƯỚC khi tính số dư, nên khoản đó không thể làm nó ném.
        final owedByMe = debt(
          id: 5,
          direction: DebtDirection.borrow,
          interest: oneP,
        );
        expect(
          () => DebtCalc.totalPayable([owedByMe], [pay(5, 1)]),
          throwsStateError,
        );
        expect(
          () => DebtCalc.netBalance([withInterest], payments),
          throwsStateError,
        );
        expect(
          () => DebtCalc.contactBalance(1, [withInterest], payments),
          throwsStateError,
        );
        expect(
          () => DebtCalc.contactTotals(1, [withInterest], payments),
          throwsStateError,
        );
        expect(
          () => DebtCalc.remainingAfter(withInterest, payments, 1),
          throwsStateError,
        );
        expect(
          () => DebtCalc.overpayBy(withInterest, payments, 1),
          throwsStateError,
        );
        expect(
          () => DebtCalc.settleAmount(withInterest, payments),
          throwsStateError,
        );
      });

      test('có today thì chạy bình thường', () {
        expect(
          DebtCalc.remaining(withInterest, payments, today: today),
          isPositive,
        );
        expect(
          DebtCalc.status(withInterest, payments, today: today),
          DebtStatus.partial,
        );
      });

      test('một khoản không lãi đứng CẠNH khoản có lãi không che mất lỗi', () {
        expect(
          () => DebtCalc.totalReceivable([debt(id: 2), withInterest], payments),
          throwsStateError,
        );
      });
    },
  );

  group('AC-DEBT-04-49 — tổng gộp gốc + lãi từng chiều (BR-60, BR-21, BR-22)', () {
    // 1.000.000đ, 1%/tháng, từ 21/08 → hôm nay 21/09 = đúng 1 tháng = 10.000đ lãi.
    final lend = debt(id: 1, interest: oneP);
    final borrow = debt(
      id: 2,
      direction: DebtDirection.borrow,
      principal: 400000,
      interest: oneP,
    );
    final settledWithInterest = debt(id: 3, principal: 500000, interest: oneP);
    final overpaidWithInterest = debt(id: 4, principal: 100000, interest: oneP);

    final all = [lend, borrow, settledWithInterest, overpaidWithInterest];
    final payments = [
      pay(
        3,
        505000,
        date: '2026-09-21',
      ), // 500.000 gốc + 5.000 lãi = đúng tất toán
      pay(4, 200000, date: '2026-09-21'), // dư
    ];

    test(
      'phải thu = gốc + lãi của khoản cho vay; phải trả = của khoản đi vay',
      () {
        // lend: 1.000.000 + 10.000 = 1.010.000; borrow: 400.000 + 4.000 = 404.000.
        expect(DebtCalc.totalReceivable(all, payments, today: today), 1010000);
        expect(DebtCalc.totalPayable(all, payments, today: today), 404000);
      },
    );

    test(
      'khoản đã tất toán không đóng góp; khoản trả dư không trừ vào tổng',
      () {
        expect(
          DebtCalc.remaining(settledWithInterest, payments, today: today),
          0,
        );
        expect(
          DebtCalc.remaining(overpaidWithInterest, payments, today: today),
          lessThan(0),
        );
        expect(
          DebtCalc.totalReceivable(all, payments, today: today),
          1010000,
          reason: 'không có 500.000 hay −101.000 lẫn vào',
        );
      },
    );

    test(
      'net = phải thu − phải trả, và hai chiều KHÔNG bị cộng vào nhau (BR-21)',
      () {
        expect(
          DebtCalc.netBalance(all, payments, today: today),
          1010000 - 404000,
        );
        final totals = DebtCalc.contactTotals(1, all, payments, today: today);
        expect(totals.receivable, 1010000);
        expect(totals.payable, 404000);
        expect(totals.net, totals.receivable - totals.payable);
      },
    );

    test(
      'isContactDone: còn một khoản có lãi chưa tất toán thì chưa "sạch nợ"',
      () {
        expect(DebtCalc.isContactDone([lend], const [], today: today), isFalse);
        expect(
          DebtCalc.isContactDone([settledWithInterest], payments, today: today),
          isTrue,
        );
        expect(
          DebtCalc.isContactDone(
            [settledWithInterest, overpaidWithInterest],
            payments,
            today: today,
          ),
          isFalse,
          reason: 'khoản trả dư không phải "đã xong" (BR-48)',
        );
      },
    );
  });

  group(
    'quá hạn và trạng thái của khoản có lãi (BR-16, BR-19, BR-20, BR-61)',
    () {
      test('đến hạn HÔM NAY chưa quá hạn, hôm sau thì quá hạn', () {
        final d = debt(dueDate: '2026-09-21', interest: oneP);

        expect(DebtCalc.isOverdue(d, const [], today), isFalse);
        expect(DebtCalc.isOverdue(d, const [], DateTime(2026, 9, 22)), isTrue);
        expect(DebtCalc.daysOverdue(d, const [], DateTime(2026, 9, 24)), 3);
      });

      test('còn dư LÃI thì chưa tất toán, dù gốc đã trả hết (AC-08)', () {
        // Trả đúng 1.000.000 gốc cũ, nhưng lãi 10.000 đã tích luỹ → còn nợ.
        // Trả 1.000.000 → 10.000 lãi trả trước, 990.000 vào gốc → còn 10.000 gốc.
        final d = debt(interest: oneP, dueDate: '2026-09-01');
        final p = [pay(1, 1000000, date: '2026-09-21')];

        expect(DebtCalc.remaining(d, p, today: today), 10000);
        expect(DebtCalc.status(d, p, today: today), DebtStatus.partial);
        expect(DebtCalc.isOverdue(d, p, today), isTrue);
      });

      test('tất toán MUỘN vẫn thoát mọi cảnh báo hạn (BR-16)', () {
        final d = debt(interest: oneP, dueDate: '2026-09-01');
        final p = [pay(1, 1010000, date: '2026-09-21')];

        expect(DebtCalc.status(d, p, today: today), DebtStatus.settled);
        expect(DebtCalc.isOverdue(d, p, today), isFalse);
        expect(DebtCalc.daysUntilDue(d, p, today), isNull);
      });

      test('chưa trả đồng nào là open dù lãi đã chạy; có trả là partial', () {
        final d = debt(interest: oneP);

        expect(DebtCalc.status(d, const [], today: today), DebtStatus.open);
        expect(
          DebtCalc.status(d, [pay(1, 1)], today: today),
          DebtStatus.partial,
        );
      });
    },
  );

  group('figures cho khoản có lãi', () {
    test(
      'remaining là số đã làm tròn gốc + lãi; status và quá hạn theo số đó',
      () {
        final d = debt(interest: oneP, dueDate: '2026-09-10');
        final f = DebtCalc.figures(d, const [], today);

        expect(f.remaining, 1010000);
        expect(f.status, DebtStatus.open);
        expect(f.isOverdue, isTrue);
        expect(f.daysOverdue, 11);
      },
    );

    test('interestOf tách gốc và lãi chính xác cho màn hình', () {
      final d = debt(interest: oneP);
      final b = DebtCalc.interestOf(d, const [], today)!;

      expect(b.principal, Van.fromDong(1000000));
      expect(b.interest, Van.fromDong(10000));
      expect(b.dueRounded, 1010000);
    });

    test('khoản trả dư: figures.remaining ÂM, không kẹp về 0', () {
      final d = debt(interest: oneP);
      final f = DebtCalc.figures(d, [
        pay(1, 1300000, date: '2026-09-21'),
      ], today);

      expect(f.remaining, -290000);
      expect(f.status, DebtStatus.settled);
    });
  });

  group('splitOrder loại khoản có lãi (interest_core Open Questions #2)', () {
    test('chỉ khoản không lãi vào danh sách chia', () {
      final plain = debt(id: 1);
      final withInterest = debt(id: 2, interest: oneP);

      final order = DebtCalc.splitOrder(
        debts: [withInterest, plain],
        payments: const [],
        direction: DebtDirection.lend,
        today: today,
      );

      expect(order.map((d) => d.id), [1]);
    });
  });
}
