import '../data/models/debt.dart';
import '../data/models/debt_direction.dart';
import '../data/models/interest_terms.dart';
import '../data/models/payment.dart';
import 'date_format.dart';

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
  ///
  /// **[today]** is read **only** for a debt with interest (`BF-DEBT-04`), whose
  /// balance changes with the calendar. A debt without interest ignores it and
  /// returns `principal - paid` exactly as before — `REQ-8.1`. Passing it for
  /// every debt is always right; **omitting it for a debt that has interest
  /// throws** rather than quietly returning the principal, because a balance that
  /// forgot its interest is a wrong number nobody would see.
  ///
  /// For a debt with interest this is the **rounded** amount owed, gốc + lãi,
  /// whole đồng (`BR-62`); the exact split is in [interestBalance] / [figures].
  static int remaining(
    Debt debt,
    Iterable<Payment> payments, {
    DateTime? today,
  }) {
    if (debt.interest == null) return debt.principal - paid(debt, payments);
    return _interestOf(debt, payments, today).dueRounded;
  }

  static DebtStatus status(
    Debt debt,
    Iterable<Payment> payments, {
    DateTime? today,
  }) {
    final paidAmount = paid(debt, payments);
    if (debt.interest == null) {
      if (paidAmount >= debt.principal) return DebtStatus.settled;
      if (paidAmount <= 0) return DebtStatus.open;
      return DebtStatus.partial;
    }
    // `BR-61` / `BR-62`: settled only when principal **and** interest are paid,
    // judged on the rounded amount — nobody can pay 0,4322 đồng.
    if (_interestOf(debt, payments, today).dueRounded <= 0) {
      return DebtStatus.settled;
    }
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
  static bool isDone(
    Debt debt,
    Iterable<Payment> payments, {
    DateTime? today,
  }) => remaining(debt, payments, today: today) == 0;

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
    Iterable<Payment> payments, {
    DateTime? today,
  }) {
    var hasAny = false;
    for (final debt in theirDebts) {
      if (!isDone(debt, payments, today: today)) return false;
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
    if (status(debt, payments, today: today) == DebtStatus.settled) {
      return false;
    }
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
    if (status(debt, payments, today: today) == DebtStatus.settled) {
      return null;
    }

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

  // -------------------------------------------------------------------------
  // Interest — BF-DEBT-04, docs/adr/0005-interest-model.md
  //
  // Everything that turns a rate into money is in this section and nowhere
  // else. Only the *terms* are ever stored; the interest is derived every time
  // (`BR-55`), so there is one implementation of it to be right or wrong.
  // -------------------------------------------------------------------------

  /// The ceiling above which the user is **warned** (never blocked) when they
  /// enter a rate — `BR-58`: **20% a year**, in [InterestTerms.ratePpm] units
  /// (`1_000_000` = 100%).
  ///
  /// Bộ luật Dân sự 2015, **Điều 468** sets 20%/năm for civil loans and makes the
  /// part above it void. Last checked **2026-09-21** — ⚖️ the owner confirms it
  /// with counsel before a build containing interest is uploaded (ADR-0005). It is
  /// a named constant, not a setting: someone who can change the ceiling can
  /// switch off the very warning that exists for them.
  static const int civilRateCapPpmPerYear = 200000;

  /// Whether [ratePpm], entered per [unit], is above [civilRateCapPpmPerYear]
  /// once expressed per year (`BR-58`, `BR-64`: a year is 12 months).
  ///
  /// Exactly 20% a year is **not** above it.
  static bool exceedsCivilRateCap(int ratePpm, InterestRateUnit unit) {
    final perYear = unit == InterestRateUnit.month ? ratePpm * 12 : ratePpm;
    return perYear > civilRateCapPpmPerYear;
  }

  /// The storage date [months] after [date] — `BR-63`. When the target month is
  /// shorter, the **last day of that month**: 31/01 + 1 month is 28/02 (29/02 in
  /// a leap year), not 03/03.
  static String termEnd(String date, int months) {
    final start = DateTime.parse(date);
    final index = start.year * 12 + (start.month - 1) + months;
    final year = index ~/ 12;
    final month = index % 12 + 1;
    // Day 0 of the next month is this month's last day.
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = start.day > lastDay ? lastDay : start.day;
    return toStorageDate(DateTime(year, month, day));
  }

  /// How many months [from] → [to] is, to the nearest whole month, on the same
  /// 30/360 count interest uses — `0` when [to] is not after [from].
  ///
  /// For the *"≈ n tháng"* label when the user has typed a due date by hand
  /// instead of choosing a term (`REQ-2.4`): the label and the interest must
  /// agree on what a month is, so it is not counted a second way in a widget.
  static int approxMonths(String from, String to) {
    final days = _ord360(DateTime.parse(to)) - _ord360(DateTime.parse(from));
    return days <= 0 ? 0 : (days + 15) ~/ 30;
  }

  /// The interest-carrying counterpart of [remaining]'s `today`: throws when a
  /// debt **with** interest is asked about without a date. That is a programming
  /// error and it must be loud — the quiet alternative is returning the bare
  /// principal, a balance that forgot its interest, on some screen nobody tests.
  static InterestBalance _interestOf(
    Debt debt,
    Iterable<Payment> payments,
    DateTime? today,
  ) {
    if (today == null) {
      throw StateError(
        'DebtCalc: debt #${debt.id} has interest, so its balance depends on the '
        'date — pass `today:` (BF-DEBT-04).',
      );
    }
    return interestBalance(debt, payments, today);
  }

  /// A calendar position on a **30/360** day count, chosen because it is
  /// **additive**: the days from *a* to *b* plus *b* to *c* are exactly the days
  /// from *a* to *c*, since each is a difference of this one number. That is what
  /// lets a debt whose principal changes mid-way be split at each payment and
  /// summed without the parts disagreeing with the whole (`BR-54`).
  ///
  /// The last day of any month counts as 30, so 31/01 → 28/02 is exactly **one
  /// month**, not 28 days of one. The price, accepted and pinned by a test: in a
  /// leap year 28/02 → 29/02 counts as 2 days.
  static int _ord360(DateTime d) {
    final lastDay = DateTime(d.year, d.month + 1, 0).day;
    final day = d.day == lastDay ? 30 : (d.day < 30 ? d.day : 30);
    return 360 * d.year + 30 * (d.month - 1) + day;
  }

  /// Interest on [baseVan] over [days] (30/360 days), in vạn — one division, so
  /// at most 0,0001 đồng is dropped per call (`BR-54`).
  ///
  /// ```text
  /// vạn = base(đồng) · 10⁴ · ratePpm · days / (10⁶ · 30 · monthsPerUnit)
  /// ```
  ///
  /// A whole month (`days == 30`) at `ratePpm` therefore gives **exactly** the
  /// monthly interest — 20.000.000đ at 2% is 400.000đ, whether the month has 28
  /// or 31 days. A year is 12 months.
  ///
  /// The product goes through `BigInt`: 10¹⁵ đồng × a rate × 360 days is far past
  /// 64 bits, and a wrapped `int` would be a wrong balance with no error. If the
  /// **result** still does not fit, it throws — an input outside anything a
  /// personal ledger holds is refused, not truncated.
  static int _segment({
    required int baseVan,
    required int ratePpm,
    required InterestRateUnit unit,
    required int days,
  }) {
    if (days <= 0 || baseVan <= 0) return 0;
    final monthsPerUnit = unit == InterestRateUnit.year ? 12 : 1;
    final numerator =
        BigInt.from(baseVan) * BigInt.from(ratePpm) * BigInt.from(days);
    final result = numerator ~/ BigInt.from(30000000 * monthsPerUnit);
    if (!result.isValidInt) {
      throw StateError('Interest overflows a 64-bit int (BF-DEBT-04).');
    }
    return result.toInt();
  }

  /// A debt with interest as it stands on [today]: principal outstanding,
  /// interest accrued and unpaid, and the rounded amount settlement turns on.
  ///
  /// Replays the debt **in time order** as a loop over events. Between two events
  /// interest accrues on one base at one rate; the events are a payment, the
  /// arrival of each whole month (compound interest only), the due date (when
  /// there is a separate overdue rate) and [today]. A payment pays **interest
  /// first, principal second** (`BR-56`).
  ///
  /// The base is the *principal still outstanding* for
  /// [InterestMethod.declining], plus the interest already folded into it when
  /// [InterestTerms.compound] (`BR-65`); and the *original principal* for
  /// [InterestMethod.fixed] (`BR-53`). In every case only until the debt is paid
  /// off or overpaid, when interest **stops** (`BR-56`). Unless compounding,
  /// interest is never charged on interest.
  ///
  /// State: `P` principal, `C` interest already folded into the principal and not
  /// yet paid, `U` interest accrued since the last whole month and not yet folded
  /// in. Without compounding `C` is always 0 and this is exactly the plain
  /// accrual: the only events are payments and [today], so every segment — and its
  /// one truncation (`BR-54`) — is what it always was.
  ///
  /// A payment takes `C` first, then `U`, then `P`: oldest interest first, which
  /// is also the interest that shrinks the base soonest. What was paid never
  /// folds in again (`BR-65`, `AC-DEBT-04-53`).
  ///
  /// **Every boundary is a difference of the same 30/360 position**, so cutting
  /// the timeline at a payment, a month or the due date adds up to exactly the
  /// uncut span — the property the day count was chosen for.
  ///
  /// Interest counts from the debt's date, or from its **due date** when
  /// [InterestTerms.startsFrom] says so (`BR-59`) — then payments made before the
  /// due date reduce the principal and earn nothing. The overdue rate (`BR-66`)
  /// applies from the day **after** the due date: a debt due today is not late
  /// (`BR-20`).
  ///
  /// A payment dated before interest starts counts as on the day it starts. A
  /// [today] before it gives zero interest, never negative (`BR-54`).
  ///
  /// Requires `debt.interest != null`; call it through [remaining], [status] or
  /// [figures] unless you specifically need the exact split.
  static InterestBalance interestBalance(
    Debt debt,
    Iterable<Payment> payments,
    DateTime today,
  ) {
    final terms = debt.interest!;
    final original = Van.fromDong(debt.principal).units;

    final startDate = terms.startsFrom == InterestStart.dueDate
        ? debt.dueDate
        : debt.date;
    if (startDate == null) {
      // The form refuses to save this; a hand-edited backup could still carry it.
      // Calculating from "some day" would be a wrong balance nobody could spot.
      throw StateError(
        'DebtCalc: debt #${debt.id} counts interest from its due date but has '
        'none (BF-DEBT-04).',
      );
    }
    final dueOrd = debt.dueDate == null
        ? null
        : _ord360(DateTime.parse(debt.dueDate!));
    // Non-null only with `startsFrom == date` — `InterestTerms` asserts it.
    final overdueRate = terms.overdueRatePpm;
    final overdueUnit = terms.overdueRateUnit;
    final hasOverdue = overdueRate != null && dueOrd != null;

    final mine = [
      for (final payment in payments)
        if (payment.debtId == debt.id) payment,
    ]..sort(_byTime);

    var principal = original;
    var capitalised = 0;
    var pending = 0;
    var interestPaid = 0;
    var cursor = _ord360(DateTime.parse(startDate));
    // A whole month after the start, then every 30 days (30/360). Only read when
    // compounding.
    var nextMonth = cursor + 30;
    var stopped = false;

    // Accrues interest from [cursor] to [toOrd], cut at every boundary.
    void advance(int toOrd) {
      while (cursor < toOrd) {
        var segmentEnd = toOrd;
        if (terms.compound && nextMonth < segmentEnd) segmentEnd = nextMonth;
        if (hasOverdue && cursor < dueOrd && dueOrd < segmentEnd) {
          segmentEnd = dueOrd;
        }

        final overdue = hasOverdue && cursor >= dueOrd;
        final base = terms.method == InterestMethod.fixed
            ? original
            : (terms.compound ? principal + capitalised : principal);
        pending += _segment(
          baseVan: base,
          ratePpm: overdue ? overdueRate : terms.ratePpm,
          unit: overdue ? overdueUnit! : terms.rateUnit,
          days: segmentEnd - cursor,
        );
        cursor = segmentEnd;

        if (terms.compound && cursor == nextMonth) {
          capitalised += pending;
          pending = 0;
          nextMonth += 30;
        }
      }
    }

    for (final payment in mine) {
      if (!stopped) advance(_ord360(DateTime.parse(payment.date)));

      var pay = Van.fromDong(payment.amount).units;
      final toCapitalised = pay < capitalised ? pay : capitalised;
      capitalised -= toCapitalised;
      pay -= toCapitalised;
      final toPending = pay < pending ? pay : pending;
      pending -= toPending;
      pay -= toPending;
      interestPaid += toCapitalised + toPending;

      // The rest goes to principal — and may take it **below zero**: that is an
      // overpayment (`BR-15`), kept exact rather than clamped.
      principal -= pay;
      if (principal <= 0) stopped = true;
    }
    if (!stopped) advance(_ord360(dateOnly(today)));

    final interest = capitalised + pending;
    return (
      principal: Van(principal),
      interest: Van(interest),
      interestPaid: Van(interestPaid),
      dueRounded: Van(principal + interest).roundedDong,
    );
  }

  /// The interest a debt **would** owe on [to] if nothing were paid — for the
  /// preview before the debt exists (`BF-DEBT-04` `REQ-7`).
  ///
  /// Builds a throwaway debt and asks [interestBalance], rather than having its own
  /// formula: a preview computed one way and a balance computed another would be
  /// two numbers for the same thing, and they would part company at exactly the
  /// options (compound, overdue rate, from the due date) that are hardest to
  /// eyeball. [dueDate] is needed for the overdue rate and for interest that
  /// starts from it.
  static Van projectedInterest({
    required int principal,
    required InterestTerms terms,
    required String date,
    String? dueDate,
    required String to,
  }) {
    final debt = Debt(
      id: 0,
      contactId: 0,
      direction: DebtDirection.lend,
      principal: principal,
      date: date,
      dueDate: dueDate,
      createdAt: 0,
      interest: terms,
    );
    return interestBalance(debt, const [], DateTime.parse(to)).interest;
  }

  /// The exact interest split of [debt] on [today], or **`null` when it has no
  /// interest** — the one question a screen asks to decide whether to draw the
  /// gốc / lãi rows at all.
  ///
  /// Deliberately **not** folded into [DebtFigures]: that record is built by hand
  /// in existing tests and passed around by code that has no interest to show, so
  /// widening it would touch every one of them. A debt without interest returns
  /// `null` here without ever touching [Van] — an amount the old code accepted
  /// (up to 15 digits) cannot start throwing (`REQ-8.1`).
  static InterestBalance? interestOf(
    Debt debt,
    Iterable<Payment> payments,
    DateTime today,
  ) => debt.interest == null ? null : interestBalance(debt, payments, today);

  /// Interest already paid on [debts], **per direction and never netted**
  /// (`BR-21`) — for the confirmation before deleting finished debts
  /// (`BF-DEBT-04` `REQ-11.3`). A debt without interest contributes nothing.
  ///
  /// History, like [principalByDirection]: it says what was paid, never what is
  /// still owed.
  static ({Van lend, Van borrow}) interestPaidByDirection(
    Iterable<Debt> debts,
    Iterable<Payment> payments,
    DateTime today,
  ) {
    var lend = Van.zero;
    var borrow = Van.zero;
    for (final debt in debts) {
      final split = interestOf(debt, payments, today);
      if (split == null) continue;
      // Exhaustive `switch`: a third direction is a compile error, not a silent
      // "borrow".
      switch (debt.direction) {
        case DebtDirection.lend:
          lend = lend + split.interestPaid;
        case DebtDirection.borrow:
          borrow = borrow + split.interestPaid;
      }
    }
    return (lend: lend, borrow: borrow);
  }

  /// Oldest first: by date, then creation time, then id — so two payments on one
  /// day always replay in the order they were entered.
  static int _byTime(Payment a, Payment b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    final byCreated = a.createdAt.compareTo(b.createdAt);
    if (byCreated != 0) return byCreated;
    return a.id.compareTo(b.id);
  }

  /// Interest on [principal] đồng from [from] to [to] **with no payments in
  /// between** — for previews before a debt exists (the projected interest over
  /// the whole term) and for tests. Both methods agree here, which is exactly
  /// `AC-DEBT-04-21`.
  static Van interestBetween({
    required int principal,
    required InterestTerms terms,
    required String from,
    required String to,
  }) => Van(
    _segment(
      baseVan: Van.fromDong(principal).units,
      ratePpm: terms.ratePpm,
      unit: terms.rateUnit,
      days: _ord360(DateTime.parse(to)) - _ord360(DateTime.parse(from)),
    ),
  );

  /// What the user has to pay to settle [debt] today, in **whole đồng** — the
  /// number to pre-fill a payment with and to put on a reminder or QR (`BR-69`).
  /// Equal to [remaining]: for a debt with interest that is already rounded, and
  /// for one without it is the plain remainder.
  ///
  /// Not clamped: `<= 0` means there is nothing left to pay.
  static int settleAmount(
    Debt debt,
    Iterable<Payment> payments, {
    DateTime? today,
  }) => remaining(debt, payments, today: today);

  /// Sum of what is still owed **to** the user across [debts].
  ///
  /// Settled debts contribute nothing, and an overpaid debt does not subtract
  /// from the total — its negative remaining is a fact about that one debt, not
  /// a reduction of what other people owe.
  ///
  /// For a debt with interest the amount counted is its **principal plus accrued
  /// interest**, rounded to whole đồng (`BR-60`) — see [remaining] for why
  /// [today] is needed.
  static int totalReceivable(
    Iterable<Debt> debts,
    Iterable<Payment> payments, {
    DateTime? today,
  }) => _sumRemaining(debts, payments, DebtDirection.lend, today);

  /// Sum of what the user still owes across [debts].
  static int totalPayable(
    Iterable<Debt> debts,
    Iterable<Payment> payments, {
    DateTime? today,
  }) => _sumRemaining(debts, payments, DebtDirection.borrow, today);

  static int _sumRemaining(
    Iterable<Debt> debts,
    Iterable<Payment> payments,
    DebtDirection direction,
    DateTime? today,
  ) {
    var total = 0;
    for (final debt in debts) {
      if (debt.direction != direction) continue;
      final left = remaining(debt, payments, today: today);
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
  static int netBalance(
    Iterable<Debt> debts,
    Iterable<Payment> payments, {
    DateTime? today,
  }) =>
      totalReceivable(debts, payments, today: today) -
      totalPayable(debts, payments, today: today);

  /// Same as [netBalance] but restricted to one contact.
  static int contactBalance(
    int contactId,
    Iterable<Debt> debts,
    Iterable<Payment> payments, {
    DateTime? today,
  }) {
    return netBalance(
      debts.where((d) => d.contactId == contactId),
      payments,
      today: today,
    );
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
    Iterable<Payment> payments, {
    DateTime? today,
  }) {
    final theirs = debts.where((d) => d.contactId == contactId);
    final receivable = totalReceivable(theirs, payments, today: today);
    final payable = totalPayable(theirs, payments, today: today);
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
    final hasInterest = debt.interest != null;
    final InterestBalance? interest = hasInterest
        ? interestBalance(debt, payments, today)
        : null;
    // Negative when overpaid, and never clamped — clamping loses the user's
    // money silently (`BR-15`). With interest this is the rounded gốc + lãi.
    final left = interest != null
        ? interest.dueRounded
        : debt.principal - paidAmount;

    final DebtStatus debtStatus;
    if (interest != null
        ? interest.dueRounded <= 0
        : paidAmount >= debt.principal) {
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
  ///
  /// With interest, [today] decides what the payment lands on — and [extra] is
  /// applied to the **rounded** amount owed, so paying exactly what the round
  /// button shows leaves `0` (`BR-62`).
  static int remainingAfter(
    Debt debt,
    Iterable<Payment> payments,
    int extra, {
    DateTime? today,
  }) => remaining(debt, payments, today: today) - extra;

  /// How much a payment of [extra] đồng would overshoot by; 0 when it wouldn't.
  ///
  /// This is the number to print in the overpayment warning (`BR-15`). It is
  /// **not** a clamped `remaining` — it is the overshoot itself, which is why it
  /// is a separate function rather than `max(0, ...)` applied to
  /// [remainingAfter] at a call site where the distinction would blur.
  static int overpayBy(
    Debt debt,
    Iterable<Payment> payments,
    int extra, {
    DateTime? today,
  }) {
    final after = remainingAfter(debt, payments, extra, today: today);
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
      // A debt with interest has a balance that moves with the calendar, so the
      // proportional split of `BR-46` has no fixed number to be proportional
      // to. `BF-PAY-03` does not cover it yet (`interest_core` Open Questions
      // #2) — leaving it out is the honest answer, not a crash and not a guess.
      if (debt.interest != null) continue;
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

/// An amount in **vạn: units of 0,0001 đồng** — the one place this app holds
/// money finer than a whole đồng.
///
/// It exists only because accrued interest is kept to 4 decimal places and shown
/// unrounded until the user asks (`BR-54`, `BR-62`; the narrow exception to
/// `BR-01` / ADR-0002). It is still an `int` — never a `double` — but a separate
/// type, so a count of 0,0001 đồng can never be added to a count of đồng by
/// accident: the compiler refuses, and that mistake would otherwise be off by a
/// factor of ten thousand with no error anywhere.
///
/// Principal, `Payment.amount`, and everything stored stay whole đồng.
extension type const Van(int units) {
  /// 1 đồng in vạn.
  static const int perDong = 10000;

  /// The largest whole-đồng amount that still fits, in vạn, in a 64-bit `int`
  /// with room for interest. About 900 nghìn tỷ đồng — far beyond any personal
  /// ledger, but stated so overflow is a refused input rather than a silent
  /// wrap-around.
  static const int maxDong = 900000000000000;

  static const Van zero = Van(0);

  /// A whole-đồng amount as vạn. Throws past [maxDong].
  factory Van.fromDong(int dong) {
    if (dong.abs() > maxDong) {
      throw StateError('Số tiền $dong đồng vượt giới hạn tính lãi.');
    }
    return Van(dong * perDong);
  }

  Van operator +(Van other) => Van(units + other.units);
  Van operator -(Van other) => Van(units - other.units);

  bool get isNegative => units < 0;

  /// **Rounded to the nearest whole đồng, half up** — `BR-62`. One rounding of
  /// the total, never of the parts.
  ///
  /// Half **up** means towards +∞, so −0,5 becomes 0: the tie between owing half
  /// a đồng and being overpaid by half a đồng resolves to *settled*, not to a
  /// phantom overpayment.
  int get roundedDong {
    final shifted = units + perDong ~/ 2;
    if (shifted >= 0) return shifted ~/ perDong;
    // `~/` truncates towards zero; floor is what "round half up" needs for
    // negatives.
    return -((-shifted + perDong - 1) ~/ perDong);
  }
}

/// What one debt with interest looks like on a given day. See
/// [DebtCalc.interestBalance].
typedef InterestBalance = ({
  /// The principal still outstanding, **exact**. Negative when overpaid
  /// (`BR-15`), never clamped. A payment that overshoots the interest by a
  /// fraction of a đồng leaves a fractional principal — kept exact on purpose
  /// (`BR-62`).
  Van principal,

  /// Interest accrued and not yet paid. Never negative; `0` once the debt is
  /// paid off or overpaid, because interest stops there (`BR-56`).
  Van interest,

  /// Interest **already paid** across every payment, exact — what the payments
  /// covered before they reached principal (`BR-56`). For describing history that is
  /// about to be deleted (`BF-DEBT-05`, `REQ-11.3`); never a balance.
  Van interestPaid,

  /// `principal + interest`, **rounded to whole đồng** — the number settlement
  /// is decided on (`BR-62`), whether or not the user pressed the round button.
  /// `> 0` still owed · `== 0` settled · `< 0` overpaid.
  int dueRounded,
});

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
