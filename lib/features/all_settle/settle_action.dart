import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_toast.dart';
import '../../data/models/debt.dart';
import '../../data/models/payment.dart';
import '../../providers/app_providers.dart';
import '../../utils/date_format.dart';
import '../../utils/debt_calc.dart';
import 'settle_confirm_dialog.dart';

/// Confirms and writes the settle-all payments (`BF-PAY-02`, REQ-3).
///
/// Lives here rather than in either screen because Sổ nợ and Sổ của đối tác run
/// the identical sequence — confirm, write one payment per selected debt, report
/// — and two copies of a money-writing loop is two places for them to drift.
///
/// **One payment per debt, amount = that debt's `remaining`** (`AC-PAY-02-02`,
/// `AC-PAY-02-04`). Never one payment spread over several debts: a payment
/// belongs to exactly one debt in this model, and a shared one would have no
/// honest `debtId`.
///
/// **No rollback** (`AF-05`). If the fourth write throws, the first three
/// payments stay — they are real repayments the user asked to record, and the
/// app has no transaction spanning them. What the user gets instead is an honest
/// count of what landed.
Future<void> runSettleSelected(BuildContext context, WidgetRef ref) async {
  final totals = ref.read(settleTotalsProvider);
  if (totals.count == 0) return;

  final today = toStorageDate(ref.read(currentDateProvider));

  final confirmed = await showSettleConfirmDialog(
    context,
    debtCount: totals.count,
    receivable: totals.receivable,
    payable: totals.payable,
    paymentDate: today,
  );
  if (!confirmed || !context.mounted) return;

  // Captured before the first `await` and reused after, so a screen that goes
  // away mid-write cannot leave the mode stuck on: reading `ref` after the loop
  // would throw on a disposed widget, and the selection would never clear.
  // Both providers are app-scoped, so holding their controllers is safe.
  final payments = ref.read(paymentsProvider.notifier);
  final selection = ref.read(settleSelectionProvider.notifier);
  final mode = ref.read(settleSelectionModeProvider.notifier);

  final work = _plan(ref, today);

  var done = 0;
  Object? firstError;
  for (final item in work) {
    try {
      await payments.add(
        debtId: item.debtId,
        amount: item.amount,
        date: item.date,
      );
      done++;
    } catch (error) {
      // Kept going on purpose: one debt deleted in another screen must not stop
      // the other five from being settled (`EC-07`, REQ-3.1). Only the first
      // error is reported — a toast listing five identical DB errors tells the
      // user nothing the count does not.
      firstError ??= error;
    }
  }

  selection.state = const <int>{};
  mode.state = false;

  if (!context.mounted) return;
  if (firstError == null) {
    AppToast.success(context, 'Đã tất toán ${work.length} khoản');
  } else {
    AppToast.error(
      context,
      'Chỉ tất toán được $done trong ${work.length} khoản: $firstError',
    );
  }
}

/// One payment to write.
typedef _SettleItem = ({int debtId, int amount, String date});

/// Every amount, decided **before** the first write.
///
/// Computed from one snapshot of the payment list rather than re-read between
/// writes: each debt's remaining depends only on its own payments, so the
/// snapshot stays correct for every later debt, and pinning it here means the
/// numbers written are the same ones the confirmation just showed.
///
/// A debt that vanished between ticking it and confirming simply is not in
/// [debtsProvider] any more and drops out here — as does one that reached zero
/// by another route, since a payment of `0 đ` would be a row recording nothing
/// (`EC-07`, `BR-15`).
List<_SettleItem> _plan(WidgetRef ref, String date) {
  final ids = ref.read(settleSelectionProvider);
  final debts = ref.read(debtsProvider).valueOrNull ?? const <Debt>[];
  final payments = ref.read(paymentsProvider).valueOrNull ?? const <Payment>[];

  final plan = <_SettleItem>[];
  for (final debt in debts) {
    if (!ids.contains(debt.id)) continue;
    // The payment is dated `date`, so what settles the debt is what it owes ON
    // that date — for a debt with interest that is not the same as tomorrow.
    final left = DebtCalc.remaining(
      debt,
      payments,
      today: parseStorageDate(date),
    );
    if (left <= 0) continue;
    plan.add((debtId: debt.id, amount: left, date: date));
  }
  return plan;
}

/// Turns settle mode on or off, always starting from an empty selection.
///
/// Clearing on the way **in** as well as out is deliberate: the selection is
/// app-scoped so both screens can settle the same debts, which means entering
/// the mode fresh could otherwise inherit ticks the user made somewhere else and
/// has since forgotten about (REQ-4).
void toggleSettleMode(WidgetRef ref) {
  final mode = ref.read(settleSelectionModeProvider.notifier);
  ref.read(settleSelectionProvider.notifier).state = const <int>{};
  mode.state = !mode.state;
}

/// Leaves settle mode without writing anything (REQ-4, `AC-PAY-02-07`).
void exitSettleMode(WidgetRef ref) {
  ref.read(settleSelectionProvider.notifier).state = const <int>{};
  ref.read(settleSelectionModeProvider.notifier).state = false;
}

/// Ticks or unticks [debtIds] as a group — one debt from the ledger, or every
/// outstanding debt of one contact from Sổ nợ.
void toggleSettleSelection(WidgetRef ref, Iterable<int> debtIds) {
  final controller = ref.read(settleSelectionProvider.notifier);
  final next = {...controller.state};
  // All-or-nothing, so a half-ticked contact row resolves to "tick the rest"
  // rather than to an ambiguous third state.
  if (debtIds.every(next.contains)) {
    next.removeAll(debtIds);
  } else {
    next.addAll(debtIds);
  }
  controller.state = next;
}
