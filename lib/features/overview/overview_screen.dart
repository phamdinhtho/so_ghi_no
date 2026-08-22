import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/money_text.dart';
import '../../providers/app_providers.dart';

/// Tổng quan — the screen that answers "am I owed, or do I owe, and how much?"
///
/// One headline number, then the two components, then what needs attention.
/// Deliberately **one** [MoneySize.display] on the screen: six numbers at equal
/// weight means the user reads none of them.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(ledgerSummaryProvider);
    final contacts = ref.watch(contactsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tổng quan')),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _LoadFailed(error: error),
        data: (data) {
          // An empty book and a book that nets to zero are different facts and
          // must not share copy — see the design skill's "Empty states".
          final isFirstRun =
              (contacts.valueOrNull?.isEmpty ?? true) &&
              data.receivable == 0 &&
              data.payable == 0;
          if (isFirstRun) return const _FirstRunEmpty();

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            children: [
              _NetBalanceCard(net: data.net),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _SubtotalCard(
                      label: 'Phải thu',
                      amount: data.receivable,
                      isReceivable: true,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _SubtotalCard(
                      label: 'Phải trả',
                      amount: data.payable,
                      isReceivable: false,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _OverdueCard(count: data.overdueCount),
            ],
          );
        },
      ),
    );
  }
}

class _NetBalanceCard extends StatelessWidget {
  const _NetBalanceCard({required this.net});

  final int net;

  @override
  Widget build(BuildContext context) {
    // Netting to zero is not "nothing owed": it can be two live 5-million debts
    // cancelling out. Say which one it is (BR-21).
    final caption = switch (net) {
      0 => 'Hai chiều đang bù trừ vừa khít',
      > 0 => 'Bạn đang được nợ',
      _ => 'Bạn đang nợ',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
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
            MoneyText(amount: net, signed: true, size: MoneySize.display),
          ],
        ),
      ),
    );
  }
}

class _SubtotalCard extends StatelessWidget {
  const _SubtotalCard({
    required this.label,
    required this.amount,
    required this.isReceivable,
  });

  final String label;
  final int amount;
  final bool isReceivable;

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
            // Unsigned: the label above already carries the direction, and a
            // "+" on a subtotal that is only ever one direction reads as noise.
            Align(
              alignment: Alignment.centerLeft,
              child: MoneyText(
                amount: amount,
                direction: null,
                muted: amount == 0,
                size: MoneySize.large,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverdueCard extends StatelessWidget {
  const _OverdueCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    // Nothing overdue is good news, not an empty list. Never render this as a
    // "no data" placeholder — that reads as something went missing.
    final isClear = count == 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(
              isClear ? Icons.check_circle_outline : Icons.schedule,
              color: isClear ? context.colors.settled : context.colors.overdue,
              semanticLabel: isClear ? null : 'Cảnh báo quá hạn',
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                isClear
                    ? 'Không có khoản nào quá hạn'
                    : '$count khoản đã quá hạn',
                style: context.text.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FirstRunEmpty extends StatelessWidget {
  const _FirstRunEmpty();

  @override
  Widget build(BuildContext context) {
    return const AppEmptyState(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Sổ của bạn đang trống',
      message:
          'Ghi lại tiền bạn cho người khác nợ và tiền bạn đang nợ — '
          'tất cả lưu trên máy này, không gửi đi đâu.',
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: Icons.error_outline,
      title: 'Không đọc được sổ',
      message: '$error',
    );
  }
}
