/// Works out **which reminders should exist** for a book, as plain data.
///
/// Pure on purpose, and it is the whole reason `BF-RMD-01` is testable at all:
/// every rule the feature has — two moments and no more (`BR-39`), nothing for a
/// settled or overdue debt, never a schedule in the past (`AF-03`), the remaining
/// balance rather than the principal (`AC-RMD-01-08`) — is a question about this
/// list. The platform layer only has to obey it.
///
/// [now] is a parameter rather than a clock read, exactly as in `debt_calc.dart`.
/// A scheduler that reads the clock internally can only be tested by waiting.
library;

import '../data/models/contact.dart';
import '../data/models/debt.dart';
import '../data/models/debt_direction.dart';
import '../data/models/payment.dart';
import 'debt_calc.dart';
import 'number_format.dart';

/// Hour of the day reminders fire, local time.
///
/// Eight in the morning, fixed. Morning so the user has the rest of the day to do
/// something about it; fixed because this is the **simple version** — see
/// `BF-RMD-01` §10, where a configurable time is named as the first thing to add
/// if anyone asks. Unlike the seven-day window, waking hours are something people
/// have a real opinion about.
const int reminderHour = 8;

/// One notification that should be pending.
typedef ReminderSlot = ({
  /// Stable across replans, so re-syncing the same book twice does not create
  /// duplicates. Derived from the debt id and which of the two moments it is.
  int id,
  int debtId,
  DateTime when,
  String title,
  String body,
});

/// Both moments of `BR-39`, as an offset in days before the due date.
///
/// The first is `dueSoonWindowDays`, not a separate 7: `BF-RMD-01` §5 requires the
/// two to be **one number**. Two windows that drift apart would have the app
/// saying different things about the same debt in the badge and in the notification.
const List<int> reminderDaysBefore = [DebtCalc.dueSoonWindowDays, 0];

/// The reminders a book should have at [now].
///
/// Returns them sorted by time, which matters only for readability of tests and
/// logs — the platform does not care about order.
List<ReminderSlot> planReminders({
  required Iterable<Debt> debts,
  required Iterable<Payment> payments,
  required Iterable<Contact> contacts,
  required DateTime now,
  String currencySymbol = 'đ',
}) {
  final names = {for (final contact in contacts) contact.id: contact.name};
  final today = DebtCalc.dateOnly(now);
  final slots = <ReminderSlot>[];

  for (final debt in debts) {
    final dueDate = debt.dueDate;
    // `BR-11` / `AC-RMD-01-04` — no deadline is a normal value, and inventing one
    // to have something to remind about would invent the reminder too.
    if (dueDate == null) continue;

    final figures = DebtCalc.figures(debt, payments, today);
    // `BR-16` / `AC-RMD-01-05` — a settled debt, including an overpaid one, has
    // nothing left to chase.
    if (figures.status == DebtStatus.settled) continue;
    // `BR-39` / `AC-RMD-01-03` — no nagging after the date has passed. Reminding
    // somebody daily of a thing they are avoiding is the fastest way to lose the
    // whole notification channel.
    if (figures.isOverdue) continue;

    final due = DateTime.parse(dueDate);
    final amount = formatMoney(
      // `AC-RMD-01-08` — the remaining balance. A notification demanding 1tr from
      // somebody who has paid 600k is wrong twice over, and this one appears on a
      // lock screen.
      figures.remaining,
      currencySymbol: currencySymbol,
    );
    final name = names[debt.contactId] ?? 'Đối tác';

    for (final (index, daysBefore) in reminderDaysBefore.indexed) {
      final when = DateTime(
        due.year,
        due.month,
        due.day - daysBefore,
        reminderHour,
      );

      // `AF-03` — never schedule in the past. Android fires a past-dated schedule
      // **immediately**, so a debt saved with a due date three days out would pop
      // a notification the instant the user tapped save.
      if (!when.isAfter(now)) continue;

      slots.add((
        id: _idFor(debt.id, index),
        debtId: debt.id,
        when: when,
        title: daysBefore == 0
            ? 'Tới hạn hôm nay'
            : 'Sắp tới hạn — còn $daysBefore ngày',
        body: '$name · còn $amount',
      ));
    }
  }

  slots.sort((a, b) => a.when.compareTo(b.when));
  return slots;
}

/// A stable notification id for one debt at one of the moments.
///
/// Two slots per debt, so the id space is interleaved rather than partitioned:
/// this keeps ids small for realistic books, where a partition by a large
/// multiplier would overflow the 32-bit id Android expects much sooner.
int _idFor(int debtId, int momentIndex) =>
    debtId * reminderDaysBefore.length + momentIndex;
