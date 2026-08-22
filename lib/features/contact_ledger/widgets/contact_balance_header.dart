import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/contact_avatar.dart';
import '../../../core/widgets/money_text.dart';
import '../../../data/models/contact.dart';
import '../../../data/models/debt_direction.dart';
import '../../../utils/debt_calc.dart';
import '../../overview/overview_state.dart';

/// One contact's net balance, the sentence that says what it means, and — when
/// they owe in both directions — both component totals.
///
/// Takes a [ContactTotals] that is already computed. Nothing here adds or
/// subtracts an amount: the two-figure rule (`BR-21`) only works if the headline
/// and the two lines under it come from the same call, and doing
/// `receivable - payable` inside a `build()` is how they drift apart.
///
/// The four captions are the point of this widget. Three genuinely different
/// situations all show **0 đ**, and giving the user the same sentence in all
/// three is a defect rather than a wording preference: "đã tất toán" printed
/// over two live 5-million debts that happen to cancel out says the money is
/// gone.
class ContactBalanceHeader extends StatelessWidget {
  const ContactBalanceHeader({
    super.key,
    required this.contact,
    required this.totals,
    required this.debtCount,
    required this.settledCount,
  });

  final Contact contact;
  final ContactTotals totals;

  /// Every debt of this contact, settled ones included — it is what separates
  /// "nothing recorded yet" from "everything is paid off".
  final int debtCount;

  /// How many of those are finished. Only rendered in the all-settled branch.
  final int settledCount;

  @override
  Widget build(BuildContext context) {
    // The same classifier the overview and the contact row use. Reused instead
    // of re-tested inline so the three screens cannot end up disagreeing about
    // the same person — that bug has already shipped once in this app.
    final state = classifyOverview(
      debtCount: debtCount,
      receivable: totals.receivable,
      payable: totals.payable,
    );

    final caption = switch (state) {
      // Never rendered: the screen shows its own empty state when the contact
      // has no debts at all. Kept exhaustive rather than defaulted.
      OverviewState.emptyBook => '',
      OverviewState.allSettled => 'Đã tất toán toàn bộ — không ai còn nợ ai',
      // Word for word the overview's sentence, on purpose: two screens saying
      // the same thing must say it the same way.
      OverviewState.nettedToZero => 'Hai chiều đang bù trừ vừa khít',
      OverviewState.outstanding =>
        totals.net > 0 ? 'Bạn đang được nợ' : 'Bạn đang nợ',
    };

    // Shown when and only when both directions are still live. For a contact who
    // only owes one way, a second card reading "0 đ" is noise; for a netted zero
    // it is the entire reason the user does not read that 0 as debt-free.
    final showComponents = totals.receivable > 0 && totals.payable > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // No name here: the AppBar already carries it, and printing
                    // it twice only gives a long name a second chance to push
                    // the balance around.
                    ContactAvatar(
                      name: contact.name,
                      colorIndex: contact.colorIndex,
                      size: 44,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            caption,
                            style: context.text.bodyMedium?.copyWith(
                              color: context.colors.onSurfaceMuted,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: MoneyText(
                              amount: totals.net,
                              // `signed`, not `direction`: this is a netted
                              // figure, so the sign itself is the direction.
                              signed: true,
                              size: MoneySize.display,
                              muted: state == OverviewState.allSettled,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (state == OverviewState.allSettled) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '$settledCount khoản đã tất toán vẫn còn trong sổ',
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showComponents) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _ComponentCard(
                  label: 'Phải thu',
                  amount: totals.receivable,
                  direction: DebtDirection.lend,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _ComponentCard(
                  label: 'Phải trả',
                  amount: totals.payable,
                  direction: DebtDirection.borrow,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ComponentCard extends StatelessWidget {
  const _ComponentCard({
    required this.label,
    required this.amount,
    required this.direction,
  });

  final String label;
  final int amount;
  final DebtDirection direction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: context.text.labelMedium?.copyWith(
                color: context.colors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            // The direction is passed even though the total is always positive:
            // deriving the colour from the sign alone painted the "Phải trả"
            // card receivable-green on the overview, the colour contradicting
            // the label right above it.
            Align(
              alignment: Alignment.centerLeft,
              child: MoneyText(
                amount: amount,
                direction: direction,
                size: MoneySize.large,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
