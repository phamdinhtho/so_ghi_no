import '../../data/models/debt.dart';
import '../../data/models/payment.dart';
import '../../utils/debt_calc.dart';

/// What one "xoá nhiều khoản đã xong" would do, decided from the book **as it
/// is right now** (`BF-DEBT-05`).
typedef DeleteSettledPlan = ({
  /// Ticked ∩ this contact ∩ [DebtCalc.isDone] ∩ still in the book. The only
  /// ids that may be deleted.
  Set<int> debtIds,

  /// Rows in `payments` belonging to [debtIds]. A count of rows, not money.
  int paymentCount,

  /// Principal of the `lend` debts in [debtIds], đồng, from
  /// [DebtCalc.principalByDirection]. History, never an amount still owed.
  int lendPrincipal,

  /// Principal of the `borrow` debts in [debtIds], đồng. Never added to or
  /// netted against [lendPrincipal] (`BR-21`).
  int borrowPrincipal,

  /// [debtIds] is every debt this contact has — outstanding and overpaid ones
  /// included — so deleting it would leave them with none (REQ-7, REQ-7.1).
  bool wholeContact,
});

/// Decides exactly which debts a delete would remove, and what the
/// confirmation must say about them.
///
/// **The one place that decides this.** The screen's ticks are a request, not a
/// decision: every condition is checked again here, so a debt that vanished, a
/// debt of somebody else, or a debt that stopped being done after it was ticked
/// (`EC-09`, `AC-DEBT-05-17`) simply is not in the plan — and a debt that is not
/// in the plan is neither counted in the dialog nor deleted.
///
/// Pure: no Flutter, no Riverpod, no clock. The action calls it again every time
/// it is about to show the confirmation (REQ-6.3).
///
/// Done means [DebtCalc.isDone], **never** `status == settled` — the latter is
/// also true of an overpaid debt, whose negative remaining is money still
/// hanging between two people (`BR-15`, `BR-48`, `BR-49`).
DeleteSettledPlan planDeleteSettled({
  required int contactId,
  required Set<int> ticked,
  required List<Debt> debts,
  required List<Payment> payments,
  // Only a debt with interest reads it (`BF-DEBT-04`): whether that debt is done
  // depends on the date. Optional so the pure planner keeps working, and its
  // tests, for a book without interest.
  DateTime? today,
}) {
  final chosen = <Debt>[];
  var theirCount = 0;
  for (final debt in debts) {
    if (debt.contactId != contactId) continue;
    theirCount++;
    if (ticked.contains(debt.id) &&
        DebtCalc.isDone(debt, payments, today: today)) {
      chosen.add(debt);
    }
  }

  final ids = {for (final debt in chosen) debt.id};
  final paymentCount = payments.where((p) => ids.contains(p.debtId)).length;
  final principal = DebtCalc.principalByDirection(chosen);

  return (
    debtIds: ids,
    paymentCount: paymentCount,
    lendPrincipal: principal.lend,
    borrowPrincipal: principal.borrow,
    // Compared by count: `ids` only ever holds this contact's debts, so equal
    // counts mean every one of theirs is in it — including the outstanding and
    // overpaid ones that can never be ticked, which is what makes this `false`
    // whenever such a debt exists.
    wholeContact: ids.isNotEmpty && ids.length == theirCount,
  );
}
