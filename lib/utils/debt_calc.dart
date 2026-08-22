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
  static int daysOverdue(Debt debt, Iterable<Payment> payments, DateTime today) {
    if (!isOverdue(debt, payments, today)) return 0;
    return dateOnly(today).difference(DateTime.parse(debt.dueDate!)).inDays;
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
  static int totalReceivable(Iterable<Debt> debts, Iterable<Payment> payments) =>
      _sumRemaining(debts, payments, DebtDirection.lend);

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
}
