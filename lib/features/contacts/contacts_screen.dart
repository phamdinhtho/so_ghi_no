import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_collapse_header.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/contact_avatar.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/contact.dart';
import '../../providers/app_providers.dart';
import '../../utils/debt_calc.dart';
import '../all_settle/settle_action.dart';
import '../all_settle/settle_bar.dart';
import '../all_settle/settle_selection_bar.dart';
import '../contact_ledger/contact_ledger_screen.dart';
import '../overview/overview_state.dart';
import 'widgets/contact_form_sheet.dart';
import 'widgets/delete_contact_dialog.dart';
import 'widgets/ledger_search_bar.dart';
import '../../core/theme/app_icons.dart';

/// Sổ nợ — the contact list, each row showing that person's net balance.
///
/// Sorted by **absolute balance, descending** rather than alphabetically: people
/// open this looking for the big number, not for the letter A.
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  /// Gathers the figures the delete confirmation needs.
  ///
  /// Note the two counts deliberately cover **different sets**: `debtCount` is
  /// every debt (settled ones are being destroyed too, and they are the user's
  /// proof of payment), while the amounts are only what is still outstanding —
  /// that is the figure with financial meaning. The dialog wording keeps them
  /// separate so the count is never read as the sum.
  ({int debtCount, int receivable, int payable}) _deletionImpact(
    WidgetRef ref,
    int contactId,
  ) {
    final debts = ref.read(debtsProvider).valueOrNull ?? const [];
    final payments = ref.read(paymentsProvider).valueOrNull ?? const [];
    final theirs = debts.where((d) => d.contactId == contactId).toList();
    final today = ref.read(currentDateProvider);

    return (
      debtCount: theirs.length,
      receivable: DebtCalc.totalReceivable(theirs, payments, today: today),
      payable: DebtCalc.totalPayable(theirs, payments, today: today),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Contact contact,
  ) async {
    final impact = _deletionImpact(ref, contact.id);

    final confirmed = await DeleteContactDialog.show(
      context,
      contactName: contact.name,
      debtCount: impact.debtCount,
      receivable: impact.receivable,
      payable: impact.payable,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(contactsProvider.notifier).delete(contact.id);
      if (!context.mounted) return;
      AppToast.success(context, 'Đã xoá ${contact.name}');
    } catch (error) {
      if (!context.mounted) return;
      AppToast.error(context, 'Không xoá được: $error');
    }
  }

  Future<void> _showRowActions(
    BuildContext context,
    WidgetRef ref,
    Contact contact,
  ) async {
    final action = await showModalBottomSheet<_RowAction>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(AppIcons.edit),
              title: const Text('Sửa'),
              onTap: () => Navigator.of(sheetContext).pop(_RowAction.edit),
            ),
            ListTile(
              leading: Icon(AppIcons.delete, color: sheetContext.scheme.error),
              title: Text(
                'Xoá',
                style: TextStyle(color: sheetContext.scheme.error),
              ),
              onTap: () => Navigator.of(sheetContext).pop(_RowAction.delete),
            ),
          ],
        ),
      ),
    );

    if (action == null || !context.mounted) return;
    switch (action) {
      case _RowAction.edit:
        await ContactFormSheet.show(context, initial: contact);
      case _RowAction.delete:
        await _confirmDelete(context, ref, contact);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One provider now, where this used to watch three and do the arithmetic
    // inline. `BF-OVW-03` added search and filter on top of that arithmetic, and
    // every acceptance criterion it brought is a question about **which rows** —
    // testable in a provider, not in a `build`.
    final view = ref.watch(ledgerRowsProvider);

    final selecting = ref.watch(settleSelectionModeProvider);
    final selection = ref.watch(settleSelectionProvider);
    final totals = ref.watch(settleTotalsProvider);
    // Debt ids, grouped by contact: what a row's checkbox ticks. Ticking a
    // person means ticking every debt of theirs that is still open — the
    // payments written are still one per debt (`AC-PAY-02-04`).
    final outstandingByContact = ref.watch(outstandingDebtIdsProvider);
    final settledExpanded = ref.watch(ledgerSettledExpandedProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sổ nợ'),
        actions: [
          if (outstandingByContact.isNotEmpty)
            SettleBar(
              selectedCount: totals.count,
              onToggleMode: () => toggleSettleMode(ref),
              onSettle: () => runSettleSelected(context, ref),
            ),
        ],
      ),
      bottomNavigationBar: selecting
          ? SettleSelectionBar(
              selectedCount: totals.count,
              total: totals.net,
              onSettle: () => runSettleSelected(context, ref),
            )
          : null,
      // The FAB would sit on top of the settle bar, and adding a new person is
      // not something anyone does halfway through picking debts to settle.
      floatingActionButton: selecting
          ? null
          : FloatingActionButton(
              onPressed: () => ContactFormSheet.show(context),
              tooltip: 'Thêm đối tác',
              child: const Icon(AppIcons.addContact),
            ),
      body: view.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppEmptyState(
          icon: AppIcons.error,
          title: 'Không đọc được danh sách',
          message: '$error',
        ),
        data: (data) {
          // `AF-01` — an empty book gets no search box and no chips. A search
          // field over nothing is a control that cannot do anything.
          if (data.total == 0) {
            return AppEmptyState(
              icon: AppIcons.addContact,
              title: 'Chưa có ai trong sổ',
              message: 'Thêm người đầu tiên để bắt đầu ghi nợ.',
              actionLabel: 'Thêm người đầu tiên',
              onAction: () => ContactFormSheet.show(context),
            );
          }

          // `BF-OVW-05` — one flat list, so a single `ListView` builds lazily:
          // the main rows, then (only when something is folded) a counted row
          // for the finished contacts, then those contacts if it is open.
          final items = <_LedgerListItem>[
            for (final row in data.rows) _RowItem(row),
            // `REQ-7` — everyone who owed has paid. Said in its own words: the
            // book is neither empty nor filtered, and the group below is right
            // there to open.
            if (data.rows.isEmpty && data.settledRows.isNotEmpty)
              const _AllClearItem(),
            if (data.settledRows.isNotEmpty)
              _SettledHeaderItem(data.settledRows.length),
            if (settledExpanded)
              for (final row in data.settledRows) _RowItem(row),
          ];

          return Column(
            children: [
              const LedgerSearchBar(),
              if (data.filtering)
                LedgerCountLine(
                  showing: data.rows.length,
                  total: data.total,
                  onClear: () => clearLedgerView(ref),
                ),
              Expanded(
                // Both lists, not just `rows`: once finished contacts moved into
                // `settledRows` (`BF-OVW-05`), a book where everyone has paid has
                // an empty `rows` — and checking `rows` alone would tell that user
                // their book "is being narrowed by a keyword or filter" when it
                // is not. That would be this message's third lie.
                child: data.rows.isEmpty && data.settledRows.isEmpty
                    // `EC-01`. Deliberately NOT "Sổ của bạn đang trống" — the
                    // book is not empty, the filter is. This app has shipped
                    // that exact confusion twice: once in the ledger's own empty
                    // state, once in the bank picker, where a confidently worded
                    // message turned a matching bug into a lie.
                    ? AppEmptyState(
                        icon: AppIcons.searchEmpty,
                        title: 'Không có đối tác nào khớp',
                        message:
                            'Sổ vẫn còn ${data.total} đối tác — đang bị thu hẹp '
                            'bởi từ khoá hoặc bộ lọc.',
                        actionLabel: 'Xem tất cả',
                        onAction: () => clearLedgerView(ref),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.screenH),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final LedgerRow row;
                          switch (items[index]) {
                            case _AllClearItem():
                              return const _AllClearNotice();
                            case _SettledHeaderItem(:final count):
                              return AppCollapseHeader(
                                label: 'Đã sạch nợ · $count người',
                                expanded: settledExpanded,
                                onToggle: () =>
                                    ref
                                            .read(
                                              ledgerSettledExpandedProvider
                                                  .notifier,
                                            )
                                            .state =
                                        !settledExpanded,
                              );
                            case _RowItem(row: final r):
                              row = r;
                          }
                          final theirDebts =
                              outstandingByContact[row.contact.id] ??
                              const <int>[];
                          // No open debts, no checkbox — the same rule the debt
                          // rows follow, one level up (`REQ-6`).
                          final selectable = selecting && theirDebts.isNotEmpty;

                          return _ContactRow(
                            contact: row.contact,
                            totals: row.totals,
                            debtCount: row.debtCount,
                            showCheckbox: selectable,
                            // Ticked only when *all* of their open debts are in
                            // the selection, so a row ticked here and then
                            // partly unticked inside the ledger stops claiming
                            // the whole person is selected.
                            isChecked:
                                theirDebts.isNotEmpty &&
                                theirDebts.every(selection.contains),
                            onCheck: selectable
                                ? (_) => toggleSettleSelection(ref, theirDebts)
                                : null,
                            // onLongPress, not onTap: tapping a row opens that
                            // person's ledger (BF-OVW-02).
                            onLongPress: selecting
                                ? null
                                : () => _showRowActions(
                                    context,
                                    ref,
                                    row.contact,
                                  ),
                            onTap: selectable
                                ? () => toggleSettleSelection(ref, theirDebts)
                                : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ContactLedgerScreen(
                                        contactId: row.contact.id,
                                      ),
                                    ),
                                  ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum _RowAction { edit, delete }

/// One entry of Sổ nợ's flat list — `BF-OVW-05`.
sealed class _LedgerListItem {
  const _LedgerListItem();
}

final class _RowItem extends _LedgerListItem {
  const _RowItem(this.row);
  final LedgerRow row;
}

/// "Nobody owes anything" — shown above the folded group, never instead of it.
final class _AllClearItem extends _LedgerListItem {
  const _AllClearItem();
}

final class _SettledHeaderItem extends _LedgerListItem {
  const _SettledHeaderItem(this.count);
  final int count;
}

/// `REQ-7` / `AC-OVW-05-08`. Not an `AppEmptyState`: that fills the screen, and
/// the counted group underneath has to stay visible — it is where everyone went.
class _AllClearNotice extends StatelessWidget {
  const _AllClearNotice();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Không còn ai nợ', style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Mọi khoản đã tất toán — mở nhóm bên dưới để xem lại.',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.contact,
    required this.totals,
    required this.debtCount,
    this.showCheckbox = false,
    this.isChecked = false,
    this.onCheck,
    this.onLongPress,
    this.onTap,
  });

  final Contact contact;
  final ContactTotals totals;

  /// Every debt of this contact, settled ones included.
  final int debtCount;

  /// Settle mode is on and this person has at least one open debt
  /// (`BF-PAY-02`, REQ-1).
  final bool showCheckbox;

  /// True only when every one of their open debts is selected.
  final bool isChecked;

  /// Null when [showCheckbox] is false.
  final ValueChanged<bool?>? onCheck;

  final VoidCallback? onLongPress;

  /// Opens this person's ledger (`BF-OVW-02`).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Classified the same way the overview classifies the whole book, for the
    // same reason: a netted zero is not "sạch nợ". This row used to test
    // `balance == 0` and print "sạch nợ", so a contact owing 1tr *and* owed 1tr
    // read as debt-free while the overview correctly said "bù trừ vừa khít" —
    // the two screens disagreed about the same person (`BR-21`).
    final state = classifyOverview(
      debtCount: debtCount,
      receivable: totals.receivable,
      payable: totals.payable,
    );

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          if (showCheckbox) ...[
            Checkbox(value: isChecked, onChanged: onCheck),
            const SizedBox(width: AppSpacing.xs),
          ],
          ContactAvatar(name: contact.name, colorIndex: contact.colorIndex),
          const SizedBox(width: AppSpacing.md),
          // The name yields space to the amount: a long name must never push
          // the number off the row, because the number is the point.
          Expanded(
            child: Text(
              contact.name,
              style: context.text.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          switch (state) {
            // No debts ever, or every one settled: genuinely clear.
            OverviewState.emptyBook || OverviewState.allSettled => Text(
              'sạch nợ',
              style: context.text.labelMedium?.copyWith(
                color: context.colors.settled,
              ),
            ),
            // Net is zero but both sides are live. Show the gross so the
            // scale isn't hidden, unsigned because neither direction wins,
            // and label it so it can't be read as settled.
            OverviewState.nettedToZero => Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                MoneyText(
                  amount: totals.receivable,
                  muted: true,
                  size: MoneySize.medium,
                ),
                Text(
                  'bù trừ',
                  style: context.text.labelMedium?.copyWith(
                    color: context.colors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
            OverviewState.outstanding => MoneyText(
              amount: totals.net,
              signed: true,
              showLabel: true,
            ),
          },
        ],
      ),
    );
  }
}
