import '../data/models/debt.dart';
import '../data/models/debt_direction.dart';
import '../data/models/payment.dart';

/// **The only place money is calculated in this app.**
///
/// Pure functions over models — no DB, no Flutter, no Riverpod, so every rule
/// here is directly unit-testable. Widgets and notifiers call these; they never
/// re-derive a balance themselves. Two implementations of the same number is how
/// they end up disagreeing.
///
/// The rules these encode are in `docs/domain_model.md`. Amounts are `int`
/// đồng throughout — see `docs/adr/0002-money-as-int.md`.
abstract final class DebtCalc {
  /// Total repaid against [debt]. Pass all payments; this filters by debt id.
  static int paid(Debt debt, Iterable<Payment> payments) {
    var total = 0;
    for (final payment in payments) {
      if (payment.debtId == debt.id) total += payment.amount;
    }
    return total;
  }

  /// What is still owed. **Goes negative when overpaid, and that is on purpose**
  /// — clamping it to zero here would silently swallow the user's money.
  static int remaining(Debt debt, Iterable<Payment> payments) =>
      debt.principal - paid(debt, payments);

  static DebtStatus status(Debt debt, Iterable<Payment> payments) {
    final paidAmount = paid(debt, payments);
    if (paidAmount >= debt.principal) return DebtStatus.settled;
    if (paidAmount <= 0) return DebtStatus.open;
    return DebtStatus.partial;
  }

  /// True when this debt is still owed and its due date has already passed.
  ///
  /// Compared **by date, not by instant**: a debt due today is not yet overdue.
  /// Taking [today] as a parameter rather than reading the clock keeps this
  /// function pure and its boundary cases testable.
  static bool isOverdue(Debt debt, Iterable<Payment> payments, DateTime today) {
    final dueDate = debt.dueDate;
    if (dueDate == null) return false;
    if (status(debt, payments) == DebtStatus.settled) return false;
    return DateTime.parse(dueDate).isBefore(dateOnly(today));
  }

  /// Days past the due date; 0 when not overdue.
  static int daysOverdue(
    Debt debt,
    Iterable<Payment> payments,
    DateTime today,
  ) {
    if (!isOverdue(debt, payments, today)) return 0;
    return dateOnly(today).difference(DateTime.parse(debt.dueDate!)).inDays;
  }

  /// How many debts are overdue right now.
  ///
  /// Delegates to [isOverdue] rather than re-testing the conditions, so the
  /// "due today isn't overdue yet" and "settled debts are never overdue" rules
  /// can't drift between the count and the badge that shows on each row.
  static int overdueCount(
    Iterable<Debt> debts,
    Iterable<Payment> payments,
    DateTime today,
  ) {
    var count = 0;
    for (final debt in debts) {
      if (isOverdue(debt, payments, today)) count += 1;
    }
    return count;
  }

  /// Strips the time component so date comparisons cannot be thrown off by the
  /// hour the user happens to open the app.
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Sum of what is still owed **to** the user across [debts].
  ///
  /// Settled debts contribute nothing, and an overpaid debt does not subtract
  /// from the total — its negative remaining is a fact about that one debt, not
  /// a reduction of what other people owe.
  static int totalReceivable(
    Iterable<Debt> debts,
    Iterable<Payment> payments,
  ) => _sumRemaining(debts, payments, DebtDirection.lend);

  /// Sum of what the user still owes across [debts].
  static int totalPayable(Iterable<Debt> debts, Iterable<Payment> payments) =>
      _sumRemaining(debts, payments, DebtDirection.borrow);

  static int _sumRemaining(
    Iterable<Debt> debts,
    Iterable<Payment> payments,
    DebtDirection direction,
  ) {
    var total = 0;
    for (final debt in debts) {
      if (debt.direction != direction) continue;
      final left = remaining(debt, payments);
      if (left > 0) total += left;
    }
    return total;
  }

  /// Net position: `> 0` they owe the user, `< 0` the user owes them, `0` clear.
  ///
  /// This nets the two directions **for display only**. It does not settle
  /// opposing debts against each other — A owing 1tr while the user owes A 500k
  /// is two live debts that happen to net to 500k. Auto-settling them would
  /// erase history. See `docs/domain_model.md` rule 4.
  static int netBalance(Iterable<Debt> debts, Iterable<Payment> payments) =>
      totalReceivable(debts, payments) - totalPayable(debts, payments);

  /// Same as [netBalance] but restricted to one contact.
  static int contactBalance(
    int contactId,
    Iterable<Debt> debts,
    Iterable<Payment> payments,
  ) {
    return netBalance(debts.where((d) => d.contactId == contactId), payments);
  }

  /// One contact's two component totals **and** their net, from one call.
  ///
  /// Returned together rather than composed at the call site because the
  /// two-figure rule (`BR-21`) puts the net and both components on the same
  /// screen: a netted zero can be hiding two live debts, so both must be shown.
  /// Computing `receivable - payable` in a provider would be money arithmetic
  /// outside this file, and worse, it would let the header drift from the two
  /// lines directly beneath it. Returning all three makes
  /// `net == receivable - payable` true *structurally* rather than by discipline.
  static ContactTotals contactTotals(
    int contactId,
    Iterable<Debt> debts,
    Iterable<Payment> payments,
  ) {
    final theirs = debts.where((d) => d.contactId == contactId);
    final receivable = totalReceivable(theirs, payments);
    final payable = totalPayable(theirs, payments);
    return (
      receivable: receivable,
      payable: payable,
      net: receivable - payable,
    );
  }

  /// Every derived value one debt row or detail header needs, in one pass.
  ///
  /// Two reasons this exists rather than five separate calls at the call site:
  ///
  /// - **Correctness.** Hand a widget a `Debt` plus the whole payment list and
  ///   its `build()` has to call five functions — and it is one review away from
  ///   someone writing `principal - paid` inline instead. Hand it a record and
  ///   there is nothing left to compute.
  /// - **Cost.** [remaining], [status], [isOverdue] and [daysOverdue] each call
  ///   [paid] themselves, so five calls means roughly five walks of the whole
  ///   payment list *per debt*. This walks it once.
  static DebtFigures figures(
    Debt debt,
    Iterable<Payment> payments,
    DateTime today,
  ) {
    final paidAmount = paid(debt, payments);
    // Negative when overpaid, and never clamped — clamping loses the user's
    // money silently (`BR-15`).
    final left = debt.principal - paidAmount;

    final DebtStatus debtStatus;
    if (paidAmount >= debt.principal) {
      debtStatus = DebtStatus.settled;
    } else if (paidAmount <= 0) {
      debtStatus = DebtStatus.open;
    } else {
      debtStatus = DebtStatus.partial;
    }

    final dueDate = debt.dueDate;
    final overdue =
        dueDate != null &&
        debtStatus != DebtStatus.settled &&
        DateTime.parse(dueDate).isBefore(dateOnly(today));

    return (
      paid: paidAmount,
      remaining: left,
      status: debtStatus,
      isOverdue: overdue,
      daysOverdue: overdue
          ? dateOnly(today).difference(DateTime.parse(dueDate)).inDays
          : 0,
    );
  }

  /// What would be left if a payment of [extra] đồng were recorded.
  ///
  /// Goes negative on overpayment, like [remaining], and is never clamped.
  /// Takes an `int` rather than a `Payment` so callers don't have to fabricate a
  /// fake row just to preview.
  static int remainingAfter(Debt debt, Iterable<Payment> payments, int extra) =>
      remaining(debt, payments) - extra;

  /// How much a payment of [extra] đồng would overshoot by; 0 when it wouldn't.
  ///
  /// This is the number to print in the overpayment warning (`BR-15`). It is
  /// **not** a clamped `remaining` — it is the overshoot itself, which is why it
  /// is a separate function rather than `max(0, ...)` applied to
  /// [remainingAfter] at a call site where the distinction would blur.
  static int overpayBy(Debt debt, Iterable<Payment> payments, int extra) {
    final after = remainingAfter(debt, payments, extra);
    return after < 0 ? -after : 0;
  }
}

/// One contact's two component totals plus their net. See
/// [DebtCalc.contactTotals].
typedef ContactTotals = ({int receivable, int payable, int net});

/// Every derived value of a single debt. See [DebtCalc.figures].
typedef DebtFigures = ({
  int paid,

  /// Negative when overpaid — never clamped to zero (`BR-15`).
  int remaining,
  DebtStatus status,
  bool isOverdue,

  /// 0 when not overdue.
  int daysOverdue,
});
