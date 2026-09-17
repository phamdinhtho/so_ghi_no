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

  /// Whether [debt] is finished and may be folded out of sight — `BR-48`:
  /// settled **and not overpaid**, which is exactly `remaining == 0`.
  ///
  /// Deliberately **not** `status == DebtStatus.settled`. That is also true of an
  /// overpaid debt, and an overpaid debt's negative remaining is money still
  /// hanging between two people (`BR-15`) — tucking it into a collapsed group is
  /// a quieter version of the very thing that rule forbids.
  ///
  /// `== 0` means "paid exactly the principal", never "nothing paid yet",
  /// because a principal is always positive (`BR-02`).
  static bool isDone(Debt debt, Iterable<Payment> payments) =>
      remaining(debt, payments) == 0;

  /// Whether a contact's whole book is finished — `BR-48`: they have **at least
  /// one** debt, and every one of them, in **both** directions, [isDone].
  ///
  /// Pass that one contact's debts; this does not filter by contact.
  ///
  /// Decided debt by debt, **never** from the net balance. Two live debts that
  /// cancel to zero (`OverviewState.nettedToZero`) are someone who still owes and
  /// is still owed, not someone who has settled up — and this codebase has
  /// already shipped that mistake once, as a "sạch nợ" label on exactly that
  /// person. Nor from `OverviewState.allSettled` / "no debts": a contact added a
  /// minute ago has never owed anything, which is not the same as having paid.
  static bool isContactDone(
    Iterable<Debt> theirDebts,
    Iterable<Payment> payments,
  ) {
    var hasAny = false;
    for (final debt in theirDebts) {
      if (!isDone(debt, payments)) return false;
      hasAny = true;
    }
    return hasAny;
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

  /// How wide the "sắp tới hạn" window is, in days — `BR-37`.
  ///
  /// Seven, and fixed rather than configurable. The reason is about the product,
  /// not the number: this warning is only ever **seen when the user opens the
  /// app**, because there is no scheduled notification yet (`BF-RMD-01`). For
  /// somebody who opens the app weekly, a three-day window is invisible — they
  /// would first see the debt once it was already overdue, which is exactly when
  /// a warning has stopped being useful.
  static const int dueSoonWindowDays = 7;

  /// Days from today until [debt] falls due, or `null` when the question does
  /// not apply.
  ///
  /// `null` for three different reasons, and lumping them together is correct
  /// here because the answer is the same in all three — no deadline warning:
  /// no due date at all (`BR-11`), already settled (`BR-16`), or already
  /// overdue (`BR-38` — "quá hạn" outranks "sắp tới hạn", and once late the
  /// countdown is stale information).
  ///
  /// `0` means **due today**, which is *not* overdue (`BR-20`). That is the
  /// boundary this project gets wrong most often, and being a day early is the
  /// worse direction: it accuses somebody of paying late while they are not.
  static int? daysUntilDue(
    Debt debt,
    Iterable<Payment> payments,
    DateTime today,
  ) {
    final dueDate = debt.dueDate;
    if (dueDate == null) return null;
    if (status(debt, payments) == DebtStatus.settled) return null;

    final days = DateTime.parse(dueDate).difference(dateOnly(today)).inDays;
    // Negative means the date has passed — that is `isOverdue`'s answer, not
    // this one's.
    return days < 0 ? null : days;
  }

  /// Whether [debt] is inside the [dueSoonWindowDays] window — `BR-37`.
  static bool isDueSoon(Debt debt, Iterable<Payment> payments, DateTime today) {
    final days = daysUntilDue(debt, payments, today);
    // `<=` on purpose: `EC-02` — exactly seven days away **is** due soon.
    return days != null && days <= dueSoonWindowDays;
  }

  /// How many of [debts] are due soon.
  ///
  /// Delegates rather than re-testing the conditions, for the same reason
  /// [overdueCount] does: two places deciding what "due soon" means is two
  /// places to disagree.
  static int dueSoonCount(
    Iterable<Debt> debts,
    Iterable<Payment> payments,
    DateTime today,
  ) {
    var count = 0;
    for (final debt in debts) {
      if (isDueSoon(debt, payments, today)) count += 1;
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

  /// Original amounts per direction — what was lent and what was borrowed,
  /// **regardless of what has been paid**.
  ///
  /// For describing history that is about to be destroyed (`BF-DEBT-05`,
  /// `BR-50`), never for a balance: nothing here subtracts a payment, so it must
  /// never be shown as something still owed. That is also why it takes no
  /// payments at all.
  ///
  /// The two sides come back separately and are never added or netted —
  /// "1.400.000" or "600.000" would describe neither side (`BR-21`).
  static ({int lend, int borrow}) principalByDirection(Iterable<Debt> debts) {
    var lend = 0;
    var borrow = 0;
    for (final debt in debts) {
      // Exhaustive `switch`, not `if lend … else …`: a third direction would be
      // a compile error here instead of being silently counted as borrowed.
      switch (debt.direction) {
        case DebtDirection.lend:
          lend += debt.principal;
        case DebtDirection.borrow:
          borrow += debt.principal;
      }
    }
    return (lend: lend, borrow: borrow);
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

    // Not overdue, not settled, has a date, and inside the window (`BR-37`).
    // Computed here rather than by calling `daysUntilDue` so this stays the
    // single pass the doc above promises.
    final int? untilDue =
        (dueDate == null || debtStatus == DebtStatus.settled || overdue)
        ? null
        : DateTime.parse(dueDate).difference(dateOnly(today)).inDays;

    return (
      paid: paidAmount,
      remaining: left,
      status: debtStatus,
      isOverdue: overdue,
      daysOverdue: overdue
          ? dateOnly(today).difference(DateTime.parse(dueDate)).inDays
          : 0,
      isDueSoon: untilDue != null && untilDue <= dueSoonWindowDays,
      daysUntilDue: untilDue,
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

  /// The order debts are listed in when splitting one amount across them —
  /// `BR-45`: overdue first, then due soon, then the rest by the date each debt
  /// arose, oldest first.
  ///
  /// **This is the order the user reads, not the order money is paid in.** The
  /// split itself is proportional (`BR-46`): every outstanding debt gets its
  /// share wherever it sits in this list. Position decides only which row is on
  /// top and which debt absorbs the rounding remainder. The name sounds like a
  /// priority queue, and that is precisely the misreading to avoid.
  ///
  /// Only debts of [direction] that are still owed come back. Settled and
  /// overpaid debts are left out, since there is nothing left to put into them
  /// (`BR-18`). This does **not** filter by contact — pass one contact's debts
  /// (`BR-44`); keeping the contact out of the signature keeps this function
  /// ignorant of screens.
  ///
  /// Inside the two deadline groups the nearer due date comes first, being the
  /// more urgent row. Every remaining tie falls back to arising date, then
  /// creation time, then id, so the same book always lists the same way — and
  /// the rounding remainder always lands on the same debt.
  static List<Debt> splitOrder({
    required Iterable<Debt> debts,
    required Iterable<Payment> payments,
    required DebtDirection direction,
    required DateTime today,
  }) {
    final ranked = <({Debt debt, int rank})>[];
    for (final debt in debts) {
      if (debt.direction != direction) continue;
      if (status(debt, payments) == DebtStatus.settled) continue;
      final int rank;
      if (isOverdue(debt, payments, today)) {
        rank = 0;
      } else if (isDueSoon(debt, payments, today)) {
        rank = 1;
      } else {
        rank = 2;
      }
      ranked.add((debt: debt, rank: rank));
    }

    ranked.sort((a, b) {
      final byRank = a.rank.compareTo(b.rank);
      if (byRank != 0) return byRank;
      if (a.rank < 2) {
        // Both have a due date in these two groups — `isOverdue` and `isDueSoon`
        // are false without one — and `yyyy-MM-dd` orders correctly as text.
        final byDue = a.debt.dueDate!.compareTo(b.debt.dueDate!);
        if (byDue != 0) return byDue;
      }
      final byDate = a.debt.date.compareTo(b.debt.date);
      if (byDate != 0) return byDate;
      final byCreated = a.debt.createdAt.compareTo(b.debt.createdAt);
      if (byCreated != 0) return byCreated;
      return a.debt.id.compareTo(b.debt.id);
    });

    return [for (final entry in ranked) entry.debt];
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

  /// `BR-37` — inside the `dueSoonWindowDays` window, not yet overdue, not
  /// settled.
  bool isDueSoon,

  /// Days until the deadline: `0` is **today**, `null` means the question does
  /// not apply (no due date, settled, or already overdue).
  ///
  /// Nullable where [daysOverdue] uses `0` for "not applicable", and the
  /// inconsistency is deliberate: here `0` is a **real answer** (due today), so
  /// it cannot double as "no answer".
  int? daysUntilDue,
});
