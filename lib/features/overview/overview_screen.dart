import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/debt_direction.dart';
import '../../providers/app_providers.dart';
import '../debt_entry/debt_entry_screen.dart';
import 'overview_state.dart';
import '../../core/theme/app_icons.dart';

/// Tổng quan — the screen that answers "am I owed, or do I owe, and how much?"
///
/// One headline number, then the two components, then what needs attention.
/// Deliberately **one** [MoneySize.display] on the screen: six numbers at equal
/// weight means the user reads none of them.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  /// Sends the user to the Sổ nợ tab. Screens can't reach their shell's State,
  /// which is why the tab index is a provider.
  void _goToLedger(WidgetRef ref) =>
      ref.read(selectedTabProvider.notifier).state = 1;

  void _openDebtEntry(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const DebtEntryScreen()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(ledgerSummaryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tổng quan')),
      // Ghi nợ lives here, not on the Sổ nợ tab: that Scaffold's FAB slot is
      // already "Thêm đối tác" (`BF-CT-01`), and two primary actions competing
      // for one corner means neither reads as the primary one. Tổng quan is the
      // first tab, so recording a debt is one tap from opening the app.
      //
      // Shown even when the book is completely empty — hiding it there would
      // leave `AF-01` (create the contact from inside the entry flow) with no
      // entry point, and an empty book is exactly the case it exists for.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DebtEntryScreen()),
        ),
        icon: const Icon(AppIcons.add),
        label: const Text('Ghi nợ'),
      ),
      body: summary.when(
        // Loading is its own state. An earlier version treated a still-loading
        // contact list as "empty", so a book with data could flash the first-run
        // screen — and `?? true` made that read as intentional.
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppEmptyState(
          icon: AppIcons.error,
          title: 'Không đọc được sổ',
          message: '$error',
        ),
        data: (data) {
          final state = classifyOverview(
            debtCount: data.debtCount,
            receivable: data.receivable,
            payable: data.payable,
          );

          if (state == OverviewState.emptyBook) {
            return AppEmptyState(
              icon: AppIcons.wallet,
              title: 'Sổ của bạn đang trống',
              message:
                  'Ghi lại tiền bạn cho người khác nợ và tiền bạn đang nợ — '
                  'tất cả lưu trên máy này, không gửi đi đâu.',
              actionLabel: 'Ghi khoản nợ đầu tiên',
              // Opens the entry form, not the contact list. Until
              // `DebtEntryScreen` existed this switched tabs, which was the
              // closest thing available — but a button labelled "ghi khoản nợ"
              // that lands on a list of people is a promise the app doesn't
              // keep, and the entry flow can create the contact itself (AF-01).
              onAction: () => _openDebtEntry(context),
            );
          }

          return ListView(
            // Extra bottom inset so the last card can scroll clear of the
            // extended FAB.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenH,
              AppSpacing.screenH,
              AppSpacing.screenH,
              AppSpacing.xxl * 3,
            ),
            children: [
              _SummaryCard(
                net: data.net,
                receivable: data.receivable,
                payable: data.payable,
                state: state,
                onTapReceivable: () =>
                    openLedgerFiltered(ref, LedgerFilter.receivable),
                onTapPayable: () =>
                    openLedgerFiltered(ref, LedgerFilter.payable),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (state == OverviewState.allSettled)
                _SettledCard(
                  debtCount: data.debtCount,
                  onViewHistory: () => _goToLedger(ref),
                )
              else ...[
                const _SectionLabel('Cần chú ý'),
                const SizedBox(height: AppSpacing.sm),
                _OverdueCard(
                  count: data.overdueCount,
                  onTap: () => openLedgerFiltered(ref, LedgerFilter.overdue),
                ),
                // `AF-01` — nothing due soon means no row at all. A line reading
                // "0 khoản sắp tới hạn" spends space to say there is nothing.
                if (data.dueSoonCount > 0) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _DueSoonCard(
                    count: data.dueSoonCount,
                    onTap: () => openLedgerFiltered(ref, LedgerFilter.dueSoon),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The screen's hero: net balance on top, the two components underneath,
/// separated by hairlines — one card, one glance, one hierarchy.
///
/// Merged from what used to be three sibling cards of equal weight. Three
/// borders at the same level made the headline compete with its own
/// breakdown; inside one card the `displayMoney` line is unambiguously the
/// thing to read first.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.net,
    required this.receivable,
    required this.payable,
    required this.state,
    required this.onTapReceivable,
    required this.onTapPayable,
  });

  final int net;
  final int receivable;
  final int payable;
  final OverviewState state;

  /// Open Sổ nợ filtered to one slice — `BF-OVW-01` step 5.
  final VoidCallback onTapReceivable;
  final VoidCallback onTapPayable;

  @override
  Widget build(BuildContext context) {
    // Three of these situations can show 0 đ, so each gets its own sentence.
    // Netting to zero is not "nothing owed" — it can be two live 5-million
    // debts cancelling out (`BR-21`).
    final caption = switch (state) {
      OverviewState.allSettled => 'Mọi khoản nợ đã tất toán',
      OverviewState.nettedToZero => 'Hai chiều đang bù trừ vừa khít',
      OverviewState.emptyBook => '',
      OverviewState.outstanding => net > 0 ? 'Bạn đang được nợ' : 'Bạn đang nợ',
    };

    return Card(
      // `InkWell` inside the Card rather than `Card.onTap`, so the ripple is
      // clipped to the card's own rounded shape.
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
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
                MoneyText(
                  amount: net,
                  signed: true,
                  size: MoneySize.display,
                  muted: state == OverviewState.allSettled,
                ),
              ],
            ),
          ),
          const Divider(),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _SubtotalCell(
                    onTap: onTapReceivable,
                    label: 'Phải thu',
                    amount: receivable,
                    direction: DebtDirection.lend,
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: context.colors.outline,
                ),
                Expanded(
                  child: _SubtotalCell(
                    onTap: onTapPayable,
                    label: 'Phải trả',
                    amount: payable,
                    direction: DebtDirection.borrow,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubtotalCell extends StatelessWidget {
  const _SubtotalCell({
    required this.label,
    required this.amount,
    required this.direction,
    required this.onTap,
  });

  final String label;
  final int amount;
  final DebtDirection direction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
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
            // Passing the direction, not null. An earlier version passed null,
            // so the colour was derived from the sign of an always-positive
            // total and the "Phải trả" card rendered in receivable green —
            // the colour contradicting the label right above it.
            Align(
              alignment: Alignment.centerLeft,
              child: MoneyText(
                amount: amount,
                direction: direction,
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

/// Muted little heading over a group of cards — hierarchy without a border.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Text(
        label,
        style: context.text.labelMedium?.copyWith(
          color: context.colors.onSurfaceMuted,
        ),
      ),
    );
  }
}

/// Shown instead of the overdue card when nothing is outstanding.
///
/// A settled book still has history, and reaching it is the whole point of
/// keeping the records — so this offers the way in rather than looking like an
/// empty screen.
class _SettledCard extends StatelessWidget {
  const _SettledCard({required this.debtCount, required this.onViewHistory});

  final int debtCount;
  final VoidCallback onViewHistory;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  AppIcons.success,
                  color: context.colors.settled,
                  semanticLabel: null,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    '$debtCount khoản nợ đã tất toán, lịch sử vẫn còn',
                    style: context.text.bodyLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onViewHistory,
                child: const Text('Xem lịch sử sổ nợ'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverdueCard extends StatelessWidget {
  const _OverdueCard({required this.count, required this.onTap});

  final int count;

  /// Opens Sổ nợ filtered to `quá hạn`.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Nothing overdue is good news, not an empty list. Never render this as a
    // "no data" placeholder — that reads as something went missing.
    final isClear = count == 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // No tap when there is nothing overdue: the filtered list would be
        // empty, and an empty list is a worse answer than the good news already
        // on the card.
        onTap: isClear ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Icon(
                isClear ? AppIcons.success : AppIcons.overdue,
                color: isClear
                    ? context.colors.settled
                    : context.colors.overdue,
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
              if (!isClear)
                Icon(
                  AppIcons.chevronRight,
                  color: context.colors.onSurfaceMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "3 khoản sắp tới hạn" — `BF-DEBT-03`, and always tappable.
///
/// It only renders when the count is above zero, so unlike [_OverdueCard] there
/// is no "good news" variant to guard against. That also means the tap always
/// leads somewhere, which is the condition `BF-DEBT-03` puts on being allowed to
/// show the count at all: this app already had one number that led nowhere for
/// the whole of v1.0, and adding a second would repeat the mistake it just fixed.
class _DueSoonCard extends StatelessWidget {
  const _DueSoonCard({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Icon(
                AppIcons.calendar,
                color: context.colors.dueSoon,
                semanticLabel: 'Sắp tới hạn',
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  '$count khoản sắp tới hạn',
                  style: context.text.bodyLarge,
                ),
              ),
              Icon(AppIcons.chevronRight, color: context.colors.onSurfaceMuted),
            ],
          ),
        ),
      ),
    );
  }
}
