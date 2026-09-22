import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_toast.dart';
import '../../data/models/contact.dart';
import '../../providers/app_providers.dart';
import '../../utils/debt_calc.dart';
import '../backup/backup_flows.dart';
import 'delete_settled_dialog.dart';
import 'delete_settled_plan.dart';

/// How a bulk delete ended, as far as the screen needs to know.
enum DeleteSettledOutcome {
  /// Nothing was deleted — cancelled, dismissed, nothing left to delete, or the
  /// write failed. The screen keeps its mode and its ticks (REQ-8, REQ-9.1).
  kept,

  /// The planned rows are gone. The screen leaves the mode (REQ-9.2).
  deleted,
}

/// Confirm → (export first) → delete, for one contact's settled debts
/// (`BF-DEBT-05`).
///
/// Loops for the same reason `importBook` does: "xuất sổ trước" must bring the
/// user back to **this** confirmation with their ticks intact, not punish them
/// for being careful by making them start over (`AF-02`, REQ-6.2).
///
/// The plan is recomputed **on every pass**, right before the dialog is shown,
/// so the numbers on screen are always the book as it is at that moment
/// (REQ-6.3). And what gets written is exactly the plan that was just shown —
/// the book is not read again between the dialog closing and the write. The
/// dialog is modal and nothing in this app writes in the background, so nothing
/// can change in between; re-reading there could only make the write differ from
/// what the user confirmed.
Future<DeleteSettledOutcome> runDeleteSettled(
  BuildContext context,
  WidgetRef ref, {
  required Contact contact,
  required Set<int> ticked,
}) async {
  while (true) {
    // Every pass after the first comes back from an `await` (the export).
    if (!context.mounted) return DeleteSettledOutcome.kept;

    final debts = ref.read(debtsProvider);
    final payments = ref.read(paymentsProvider);
    // A plan built on a list that is still loading would report every debt as
    // unpaid — and so plan to delete nothing, or count the wrong payments.
    if (debts is! AsyncData || payments is! AsyncData) {
      AppToast.error(context, 'Sổ đang tải, thử lại sau một giây.');
      return DeleteSettledOutcome.kept;
    }

    final plan = planDeleteSettled(
      contactId: contact.id,
      ticked: ticked,
      debts: debts.requireValue,
      payments: payments.requireValue,
      today: ref.read(currentDateProvider),
    );
    // The bar already disables "Xoá" at zero; this is the second layer, for a
    // tick whose debt stopped being done (`AC-DEBT-05-18`, `-17`).
    if (plan.debtIds.isEmpty) return DeleteSettledOutcome.kept;

    // Only when one of the debts has interest, so a book without it shows the
    // dialog exactly as before (`BF-DEBT-04` `REQ-11.3`).
    final chosen = debts.requireValue
        .where((d) => plan.debtIds.contains(d.id))
        .toList();
    final paidInterest = chosen.any((d) => d.interest != null)
        ? DebtCalc.interestPaidByDirection(
            chosen,
            payments.requireValue,
            ref.read(currentDateProvider),
          )
        : null;

    final choice = await showDeleteSettledDialog(
      context,
      plan: plan,
      contactName: contact.name,
      interestPaid: paidInterest,
    );
    if (!context.mounted) return DeleteSettledOutcome.kept;

    switch (choice) {
      case null:
      case DeleteSettledChoice.cancel:
        return DeleteSettledOutcome.kept;

      case DeleteSettledChoice.exportFirst:
        // Result ignored on purpose: exported, failed, or backed out of — every
        // one of those returns here, and none of them deletes anything.
        // `exportBook` reports its own outcome.
        await exportBook(context, ref);
        if (!context.mounted) return DeleteSettledOutcome.kept;
        continue;

      case DeleteSettledChoice.deleteDebts:
        final notifier = ref.read(debtsProvider.notifier);
        try {
          await notifier.deleteMany(plan.debtIds);
        } catch (error) {
          // Rule 9. Saying nothing was lost is the useful half: after a failed
          // delete the first question is "did half of it go?" (`BR-51`).
          if (context.mounted) {
            AppToast.error(
              context,
              'Không xoá được — chưa khoản nào bị xoá: $error',
            );
          }
          return DeleteSettledOutcome.kept;
        }
        if (context.mounted) {
          AppToast.success(
            context,
            'Đã xoá ${plan.debtIds.length} khoản đã tất toán',
          );
        }
        return DeleteSettledOutcome.deleted;

      case DeleteSettledChoice.deleteDebtsAndContact:
        final notifier = ref.read(contactsProvider.notifier);
        try {
          // The cascade takes every debt and payment with the contact, and
          // `ContactsNotifier.delete` drops both caches (`BR-09`).
          await notifier.delete(contact.id);
        } catch (error) {
          if (context.mounted) {
            AppToast.error(
              context,
              'Không xoá được — ${contact.name} vẫn còn nguyên: $error',
            );
          }
          return DeleteSettledOutcome.kept;
        }
        // Shown before the ledger's own post-frame pop runs, and `AppToast`
        // lives in the navigator's overlay, so it outlasts the route.
        if (context.mounted) {
          AppToast.success(
            context,
            'Đã xoá ${contact.name} và ${plan.debtIds.length} khoản',
          );
        }
        return DeleteSettledOutcome.deleted;
    }
  }
}
