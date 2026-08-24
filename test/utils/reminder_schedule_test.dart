import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/reminder_schedule.dart';

import '../support/money_chars.dart';

/// `BF-RMD-01` in full, without a device.
///
/// Every rule the feature has is a question about the returned list, which is why
/// the planner is a pure function: whether a settled debt is silent (`BR-40`),
/// whether an overdue one is left alone (`BR-39`), whether anything is ever
/// scheduled in the past (`AF-03`). A scheduler that read the clock and called the
/// platform itself could only be checked by waiting until tomorrow.
void main() {
  // 24 August 2026, 10:00 — deliberately **after** this morning's 08:00 slot, so
  // "today at 08:00" is in the past and the past-schedule guard gets exercised.
  final now = DateTime(2026, 8, 24, 10);

  const anhBa = Contact(id: 7, name: 'Anh Ba', colorIndex: 0, createdAt: 1);
  const chiTu = Contact(id: 8, name: 'Chị Tư', colorIndex: 1, createdAt: 2);

  Debt debt({
    int id = 1,
    int contactId = 7,
    String? dueDate,
    int principal = 1000000,
    DebtDirection direction = DebtDirection.lend,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    dueDate: dueDate,
    createdAt: id,
  );

  Payment pay(int amount, {int debtId = 1}) => Payment(
    id: 1,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 1,
  );

  /// A due date [days] from "today".
  String dueIn(int days) {
    final date = now.add(Duration(days: days));
    return '${date.year}-${date.month.toString().padLeft(2, '0')}'
        '-${date.day.toString().padLeft(2, '0')}';
  }

  List<ReminderSlot> plan({
    required List<Debt> debts,
    List<Payment> payments = const [],
    List<Contact> contacts = const [anhBa, chiTu],
    DateTime? at,
  }) => planReminders(
    debts: debts,
    payments: payments,
    contacts: contacts,
    now: at ?? now,
  );

  group('BR-39 — đúng hai mốc, không hơn', () {
    test('AC-RMD-01-01 — a debt 20 days out gets two reminders', () {
      final slots = plan(debts: [debt(dueDate: dueIn(20))]);

      expect(slots, hasLength(2));
      // 7 days before the due date, then the due date itself, both at 08:00.
      expect(slots[0].when, DateTime(2026, 9, 6, 8));
      expect(slots[1].when, DateTime(2026, 9, 13, 8));
    });

    test('both moments fire at 08:00 local', () {
      final slots = plan(debts: [debt(dueDate: dueIn(30))]);
      for (final slot in slots) {
        expect(slot.when.hour, reminderHour);
        expect(slot.when.minute, 0);
      }
    });

    test('the early moment uses the same window as the badge', () {
      // `BF-RMD-01` §5 — one number, not two. If these drifted apart the badge
      // and the notification would disagree about the same debt.
      expect(reminderDaysBefore.first, 7);
      expect(reminderDaysBefore, [7, 0]);
    });

    test('nothing beyond the two moments, however far out the date is', () {
      expect(plan(debts: [debt(dueDate: dueIn(400))]), hasLength(2));
    });
  });

  group('AF-03 — không bao giờ hẹn ở quá khứ', () {
    test('AC-RMD-01-02 — a debt 3 days out gets ONE reminder', () {
      // The 7-days-before moment already passed, so only the due date is left.
      // Scheduling the past one would make Android fire it **immediately** — a
      // notification popping the instant the user taps save.
      final slots = plan(debts: [debt(dueDate: dueIn(3))]);

      expect(slots, hasLength(1));
      expect(slots.single.when, DateTime(2026, 8, 27, 8));
      expect(slots.single.title, 'Tới hạn hôm nay');
    });

    test('a debt due TODAY gets nothing — 08:00 has gone', () {
      // `now` is 10:00. Today's slot is behind us, and `BR-39` has no later one.
      expect(plan(debts: [debt(dueDate: dueIn(0))]), isEmpty);
    });

    test('a debt due today DOES get a reminder when it is still early', () {
      // Same debt, same day, planned at 06:00 instead. The only difference is the
      // clock, which is why the clock is a parameter.
      final slots = plan(
        debts: [debt(dueDate: '2026-08-24')],
        at: DateTime(2026, 8, 24, 6),
      );

      expect(slots, hasLength(1));
      expect(slots.single.when, DateTime(2026, 8, 24, 8));
    });

    test('a debt due in exactly 7 days gets one, not two', () {
      // The early moment lands on today at 08:00, which has passed.
      expect(plan(debts: [debt(dueDate: dueIn(7))]), hasLength(1));
    });

    test('a debt due in 8 days gets both', () {
      final slots = plan(debts: [debt(dueDate: dueIn(8))]);
      expect(slots, hasLength(2));
      expect(slots.first.when, DateTime(2026, 8, 25, 8));
    });
  });

  group('AC-RMD-01-03..05 — khi nào KHÔNG nhắc', () {
    test('an overdue debt is left alone', () {
      // `BR-39`. The in-app warning still shows it; a daily notification about a
      // thing the user is avoiding is how the whole channel gets muted.
      expect(plan(debts: [debt(dueDate: dueIn(-1))]), isEmpty);
      expect(plan(debts: [debt(dueDate: dueIn(-100))]), isEmpty);
    });

    test('AC-RMD-01-04 — no due date, no reminder, no invented date', () {
      expect(plan(debts: [debt()]), isEmpty);
    });

    test('AC-RMD-01-05 — a settled debt is silent', () {
      // The single most important cancellation (`BR-40`, `EC-01`): one reminder
      // to repay something already repaid teaches the user that this app's
      // notifications are not worth reading.
      expect(
        plan(
          debts: [debt(dueDate: dueIn(20))],
          payments: [pay(1000000)],
        ),
        isEmpty,
      );
    });

    test('EC-03 — an OVERPAID debt is silent too', () {
      expect(
        plan(
          debts: [debt(dueDate: dueIn(20))],
          payments: [pay(1200000)],
        ),
        isEmpty,
      );
    });

    test('EC-02 — a PARTLY paid debt is still reminded about', () {
      // `BR-14` — still money outstanding, still a deadline.
      expect(
        plan(
          debts: [debt(dueDate: dueIn(20))],
          payments: [pay(600000)],
        ),
        hasLength(2),
      );
    });

    test('an empty book plans nothing', () {
      expect(plan(debts: const []), isEmpty);
    });
  });

  group('AC-RMD-01-08 — nội dung nêu số CÒN LẠI', () {
    test('a partly paid debt shows the remaining, not the principal', () {
      final slots = plan(
        debts: [debt(dueDate: dueIn(20), principal: 1000000)],
        payments: [pay(600000)],
      );

      // 400.000, not 1.000.000. This text lands on a lock screen, so getting it
      // wrong is both an error and an insult.
      expect(slots.first.body, 'Anh Ba · còn ${money('400.000')}');
      expect(slots.first.body.contains('1.000.000'), isFalse);
    });

    test('names the right contact', () {
      final slots = plan(
        debts: [debt(id: 2, contactId: 8, dueDate: dueIn(20))],
      );
      expect(slots.first.body, startsWith('Chị Tư ·'));
    });

    test('falls back to a neutral word when the contact is missing', () {
      // Not reachable through the app — a debt always has a contact — but a
      // planner that throws on a dangling id would take out the whole schedule
      // for one bad row.
      final slots = plan(
        debts: [debt(dueDate: dueIn(20), contactId: 999)],
        contacts: const [],
      );
      expect(slots.first.body, startsWith('Đối tác ·'));
    });

    test('the two titles say different things', () {
      final slots = plan(debts: [debt(dueDate: dueIn(20))]);
      expect(slots[0].title, 'Sắp tới hạn — còn 7 ngày');
      expect(slots[1].title, 'Tới hạn hôm nay');
    });
  });

  group('mã thông báo', () {
    test('is stable across replans, so re-syncing does not duplicate', () {
      final first = plan(debts: [debt(dueDate: dueIn(20))]);
      final second = plan(debts: [debt(dueDate: dueIn(20))]);

      expect(first.map((s) => s.id), second.map((s) => s.id));
    });

    test('is unique across debts and across the two moments', () {
      final slots = plan(
        debts: [
          debt(id: 1, dueDate: dueIn(20)),
          debt(id: 2, dueDate: dueIn(25)),
          debt(id: 3, dueDate: dueIn(30)),
        ],
      );

      expect(slots, hasLength(6));
      expect(slots.map((s) => s.id).toSet(), hasLength(6));
    });

    test('carries the debt id, so a caller can cancel per debt', () {
      final slots = plan(debts: [debt(id: 42, dueDate: dueIn(20))]);
      expect(slots.every((s) => s.debtId == 42), isTrue);
    });
  });

  group('nhiều khoản', () {
    test('EC-07 — one reminder per debt, even on the same day', () {
      // Accepted in the simple version; `BF-RMD-01` §10 records a digest as the
      // fix when this becomes a real annoyance.
      final slots = plan(
        debts: [
          debt(id: 1, dueDate: dueIn(20)),
          debt(id: 2, contactId: 8, dueDate: dueIn(20)),
        ],
      );

      expect(slots, hasLength(4));
      expect(
        slots.where((s) => s.when == DateTime(2026, 9, 6, 8)),
        hasLength(2),
      );
    });

    test('sorted by time', () {
      final slots = plan(
        debts: [
          debt(id: 1, dueDate: dueIn(40)),
          debt(id: 2, dueDate: dueIn(15)),
          debt(id: 3, dueDate: dueIn(25)),
        ],
      );

      for (var i = 1; i < slots.length; i++) {
        expect(
          slots[i].when.isBefore(slots[i - 1].when),
          isFalse,
          reason: 'slot $i out of order',
        );
      }
    });

    test('a borrow debt is reminded about as well', () {
      // `BR-03` — direction does not decide whether there is a deadline. The user
      // wanting to be reminded of what **they** owe is at least as important.
      final slots = plan(
        debts: [debt(dueDate: dueIn(20), direction: DebtDirection.borrow)],
      );
      expect(slots, hasLength(2));
    });
  });
}
