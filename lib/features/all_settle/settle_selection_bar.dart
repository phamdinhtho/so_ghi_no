import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/money_text.dart';

/// Footer bar for "tất toán nhiều khoản" (`BF-PAY-02`): how many debts are
/// checked, what they add up to, and the button that commits it.
///
/// Sits in `Scaffold.bottomNavigationBar` while the selection mode is on, so the
/// running total stays on screen while the user scrolls a long ledger — a total
/// pinned to the end of the list is exactly where it cannot be read from
/// (`REQ-2`, `REQ-2.1`).
///
/// It computes nothing. [total] arrives already summed by the screen through
/// `DebtCalc.netBalance` over the selected debts, because `utils/debt_calc.dart`
/// is the only place in this app allowed to add money up (`Rule 2`). Adding the
/// remainings here would be a second implementation of a number the ledger
/// header already shows, and the two would disagree the first time an overpaid
/// debt slipped into the selection.
class SettleSelectionBar extends StatelessWidget {
  const SettleSelectionBar({
    super.key,
    required this.selectedCount,
    required this.total,
    required this.onSettle,
  });

  /// How many debts are checked.
  final int selectedCount;

  /// Net total of the checked debts, in đồng, from `DebtCalc.netBalance`:
  /// positive means the selection is money coming **in**, negative money going
  /// **out**. Signed rather than two separate figures because the button below
  /// it is a single action over the whole selection.
  final int total;

  /// Called when "Tất toán" is tapped. The screen opens the confirm dialog —
  /// this bar never writes a payment itself.
  final VoidCallback onSettle;

  @override
  Widget build(BuildContext context) {
    final enabled = selectedCount > 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.scheme.surface,
        // A hairline, not a shadow. In dark mode a shadow over a near-black
        // background separates nothing (see the design system's dark-mode
        // note), so the edge has to be drawn.
        border: Border(top: BorderSide(color: context.colors.outlineSubtle)),
      ),
      child: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.screenH),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    enabled
                        ? 'Đang chọn $selectedCount khoản'
                        : 'Chưa chọn khoản nào',
                    style: context.text.labelMedium?.copyWith(
                      color: context.colors.onSurfaceMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // `signed`, not `direction`: the selection can hold debts of
                  // both directions, so no single direction describes it — the
                  // sign is the only honest encoding, and `MoneyText` pairs it
                  // with the colour rather than leaving colour to carry it
                  // alone (`Rule 4`).
                  MoneyText(amount: total, signed: true, size: MoneySize.large),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            // `FilledButton`, in the indigo primary — not `scheme.error`. This
            // creates payments, it does not destroy anything, and a red button
            // here would spend the app's danger colour on a routine action.
            FilledButton(
              onPressed: enabled ? onSettle : null,
              child: const Text('Tất toán'),
            ),
          ],
        ),
      ),
    );
  }
}
