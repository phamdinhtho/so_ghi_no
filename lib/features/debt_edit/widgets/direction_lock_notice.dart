import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../data/models/debt_direction.dart';
import '../../../core/theme/app_icons.dart';

/// Chiều nợ, read-only — and the way out of it.
///
/// In edit mode this **replaces** `DirectionPicker` entirely. It does not render
/// a disabled `SegmentedButton`, and that is the whole point of the widget: a
/// greyed-out control with no explanation is a dead end, and `AF-02` forbids
/// exactly that. So this says three things instead (REQ-1.1):
///
/// 1. which way the debt points — icon **and** words, never colour alone
///    (Rule 4);
/// 2. that the direction cannot be changed on an existing debt (`BR-10`);
/// 3. that the fix is to delete this debt and enter it again the right way
///    round — as a button that actually goes there.
///
/// No money and no provider here: it takes a direction and a callback.
class DirectionLockNotice extends StatelessWidget {
  const DirectionLockNotice({
    super.key,
    required this.direction,
    required this.onFixDirection,
  });

  /// The debt's stored direction. Never `null` — an existing debt always has
  /// one, unlike the entry form where "chưa chọn" is a legal state.
  final DebtDirection direction;

  /// Runs the delete-then-re-enter flow (`AF-02`, REQ-1.2). Wired to a
  /// confirmation by the screen, because it destroys every payment of this debt.
  final VoidCallback onFixDirection;

  bool get _isReceivable => direction == DebtDirection.lend;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Same colour vocabulary as MoneyText, but the icon and the two labels
    // below carry the meaning on their own.
    final color = _isReceivable ? colors.receivable : colors.payable;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chiều nợ',
            style: context.text.labelLarge?.copyWith(
              color: colors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                _isReceivable ? AppIcons.lend : AppIcons.borrow,
                color: color,
                size: 20,
                semanticLabel: _isReceivable ? 'Phải thu' : 'Phải trả',
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  _isReceivable
                      ? 'Tôi cho vay — phải thu'
                      : 'Tôi đi vay — phải trả',
                  style: context.text.bodyLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              // The lock is stated in words below; this only reinforces it.
              Icon(
                AppIcons.locked,
                size: 18,
                color: colors.onSurfaceMuted,
                semanticLabel: null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Chiều nợ không sửa được sau khi đã ghi. Muốn đổi chiều thì xoá '
            'khoản này rồi ghi lại đúng chiều.',
            style: context.text.bodyMedium?.copyWith(
              color: colors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onFixDirection,
              icon: const Icon(AppIcons.swap, size: 18),
              label: const Text('Xoá và ghi lại đúng chiều'),
            ),
          ),
        ],
      ),
    );
  }
}
