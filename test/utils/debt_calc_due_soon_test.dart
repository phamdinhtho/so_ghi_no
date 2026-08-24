import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// `BR-37` and `BR-38`, which are almost entirely about **boundaries**.
///
/// Two of them, and getting either one wrong is worse in a specific direction:
///
/// - **Due today** must be *sắp tới hạn*, never *quá hạn* (`BR-20`). Being a day
///   early accuses somebody of paying late while they are not.
/// - **Exactly seven days** must be inside the window (`EC-02`). Being a day
///   short makes the warning invisible to anyone who opens the app weekly, which
///   is the whole reason the window is seven and not three.
void main() {
  final today = DateTime(2026, 8, 24);

  Debt debt({String? dueDate, int principal = 1000000}) => Debt(
    id: 1,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: principal,
    date: '2026-08-01',
    dueDate: dueDate,
    createdAt: 1,
  );

  Payment pay(int amount) => Payment(
    id: 1,
    debtId: 1,
    amount: amount,
    date: '2026-08-10',
    createdAt: 1,
  );

  /// A due date [days] from today, so the tests read as intent rather than as
  /// dates that have to be checked against a calendar by hand.
  String dueIn(int days) {
    final date = today.add(Duration(days: days));
    return '${date.year}-${date.month.toString().padLeft(2, '0')}'
        '-${date.day.toString().padLeft(2, '0')}';
  }

  group('BR-37 — cửa sổ 7 ngày', () {
    test('the window is seven days, and that is a fixed constant', () {
      expect(DebtCalc.dueSoonWindowDays, 7);
    });

    test('AC-DEBT-03-03 — exactly 7 days is inside, 8 is not', () {
      // `EC-02`. The inclusive edge matters: a debt landing exactly on the
      // boundary is the common case for anyone who lends in weeks.
      expect(
        DebtCalc.isDueSoon(debt(dueDate: dueIn(7)), const [], today),
        isTrue,
      );
      expect(
        DebtCalc.isDueSoon(debt(dueDate: dueIn(8)), const [], today),
        isFalse,
      );
    });

    test('AC-DEBT-03-01 — a debt 5 days out is due soon, with 5 days left', () {
      final d = debt(dueDate: dueIn(5));
      expect(DebtCalc.isDueSoon(d, const [], today), isTrue);
      expect(DebtCalc.daysUntilDue(d, const [], today), 5);
    });

    test('AC-DEBT-03-02 — due TODAY is due soon with 0 days, not overdue', () {
      // `BR-20`, the boundary this project gets wrong most often.
      final d = debt(dueDate: dueIn(0));
      expect(DebtCalc.isDueSoon(d, const [], today), isTrue);
      expect(DebtCalc.daysUntilDue(d, const [], today), 0);
      expect(DebtCalc.isOverdue(d, const [], today), isFalse);
    });

    test('tomorrow is due soon with 1 day', () {
      expect(
        DebtCalc.daysUntilDue(debt(dueDate: dueIn(1)), const [], today),
        1,
      );
    });

    test('a debt far in the future is not due soon and has no countdown', () {
      final d = debt(dueDate: dueIn(90));
      expect(DebtCalc.isDueSoon(d, const [], today), isFalse);
      // `daysUntilDue` still answers — it is a distance, not a warning.
      expect(DebtCalc.daysUntilDue(d, const [], today), 90);
    });
  });

  group('BR-38 — quá hạn và tất toán đè lên sắp tới hạn', () {
    test('AC-DEBT-03-04 — an overdue debt is not "due soon"', () {
      // Once late, the countdown is stale information. `daysUntilDue` returns
      // null rather than a negative number, so no caller can accidentally render
      // "còn -2 ngày".
      final d = debt(dueDate: dueIn(-2));
      expect(DebtCalc.isOverdue(d, const [], today), isTrue);
      expect(DebtCalc.isDueSoon(d, const [], today), isFalse);
      expect(DebtCalc.daysUntilDue(d, const [], today), isNull);
    });

    test('AC-DEBT-03-06 — a settled debt escapes the window entirely', () {
      // `BR-16`. Even settled *late*: nothing left to do means nothing to warn
      // about.
      final d = debt(dueDate: dueIn(3));
      expect(DebtCalc.isDueSoon(d, [pay(1000000)], today), isFalse);
      expect(DebtCalc.daysUntilDue(d, [pay(1000000)], today), isNull);
    });

    test('EC-05 — an OVERPAID debt escapes too', () {
      // `BR-15` — remaining goes negative, and negative still means settled for
      // the purposes of a deadline.
      final d = debt(dueDate: dueIn(3));
      expect(DebtCalc.isDueSoon(d, [pay(1200000)], today), isFalse);
    });

    test('AC-DEBT-03-05 — a PARTLY paid debt is still warned about', () {
      // `BR-14` — a partial payment does not settle anything, so the deadline is
      // still the thing to act on.
      final d = debt(dueDate: dueIn(4));
      expect(DebtCalc.isDueSoon(d, [pay(600000)], today), isTrue);
      expect(DebtCalc.daysUntilDue(d, [pay(600000)], today), 4);
    });

    test('a debt settled late is neither overdue nor due soon', () {
      final d = debt(dueDate: dueIn(-30));
      expect(DebtCalc.isOverdue(d, [pay(1000000)], today), isFalse);
      expect(DebtCalc.isDueSoon(d, [pay(1000000)], today), isFalse);
    });
  });

  group('AC-DEBT-03-07 / BR-11 — không có hạn trả', () {
    test('no due date means no warning and no invented date', () {
      final d = debt();
      expect(DebtCalc.isDueSoon(d, const [], today), isFalse);
      expect(DebtCalc.daysUntilDue(d, const [], today), isNull);
      expect(DebtCalc.isOverdue(d, const [], today), isFalse);
    });
  });

  group('AC-DEBT-03-08 — dueSoonCount', () {
    test('counts only what is inside the window', () {
      final debts = [
        debt(dueDate: dueIn(0)), // hôm nay
        debt(dueDate: dueIn(7)), // đúng biên
        debt(dueDate: dueIn(8)), // ngoài biên
        debt(dueDate: dueIn(-1)), // quá hạn
        debt(), // không hạn
      ];

      expect(DebtCalc.dueSoonCount(debts, const [], today), 2);
    });

    test('is zero for an empty book', () {
      expect(DebtCalc.dueSoonCount(const [], const [], today), 0);
    });

    test('never counts the same debt as both overdue and due soon', () {
      // `BR-38` — a debt is one or the other, so the two counts partition the
      // dated debts instead of overlapping. Overlapping would let the overview
      // report more warnings than there are debts.
      final debts = [
        debt(dueDate: dueIn(-1)),
        debt(dueDate: dueIn(2)),
        debt(dueDate: dueIn(30)),
      ];

      expect(DebtCalc.overdueCount(debts, const [], today), 1);
      expect(DebtCalc.dueSoonCount(debts, const [], today), 1);
    });
  });

  group('figures — một lượt tính, cùng câu trả lời', () {
    test('agrees with the standalone helpers', () {
      // `DebtCalc.figures` computes the whole set in one pass for performance, so
      // it duplicates the conditions. This is the test that keeps the duplicate
      // honest — the exact bug class the doc on `figures` warns about.
      for (final days in [-5, -1, 0, 1, 7, 8, 60]) {
        final d = debt(dueDate: dueIn(days));
        final f = DebtCalc.figures(d, const [], today);

        expect(
          f.isDueSoon,
          DebtCalc.isDueSoon(d, const [], today),
          reason: 'isDueSoon at $days days',
        );
        expect(
          f.daysUntilDue,
          DebtCalc.daysUntilDue(d, const [], today),
          reason: 'daysUntilDue at $days days',
        );
        expect(
          f.isOverdue,
          DebtCalc.isOverdue(d, const [], today),
          reason: 'isOverdue at $days days',
        );
      }
    });

    test('agrees for a settled debt and a partly paid one', () {
      final d = debt(dueDate: dueIn(3));
      for (final payments in [
        <Payment>[],
        [pay(600000)],
        [pay(1000000)],
        [pay(1200000)],
      ]) {
        final f = DebtCalc.figures(d, payments, today);
        expect(f.isDueSoon, DebtCalc.isDueSoon(d, payments, today));
        expect(f.daysUntilDue, DebtCalc.daysUntilDue(d, payments, today));
      }
    });

    test('a debt with no due date has no due-soon fields set', () {
      final f = DebtCalc.figures(debt(), const [], today);
      expect(f.isDueSoon, isFalse);
      expect(f.daysUntilDue, isNull);
    });
  });

  group('EC-08 — qua nửa đêm', () {
    test('AC-DEBT-03-12 — 8 days becomes 7 when the date rolls over', () {
      // Pure arithmetic on the `today` parameter, which is why it is a parameter:
      // the same debt answers differently tomorrow without anything being stored
      // or refreshed.
      final d = debt(dueDate: dueIn(8));

      expect(DebtCalc.isDueSoon(d, const [], today), isFalse);
      expect(
        DebtCalc.isDueSoon(d, const [], today.add(const Duration(days: 1))),
        isTrue,
      );
    });

    test('due today becomes overdue tomorrow', () {
      final d = debt(dueDate: dueIn(0));
      final tomorrow = today.add(const Duration(days: 1));

      expect(DebtCalc.isDueSoon(d, const [], today), isTrue);
      expect(DebtCalc.isOverdue(d, const [], tomorrow), isTrue);
      expect(DebtCalc.isDueSoon(d, const [], tomorrow), isFalse);
    });
  });
}
