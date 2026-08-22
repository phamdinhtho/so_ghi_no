import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/contact_avatar.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/contact.dart';
import '../../providers/app_providers.dart';
import '../../utils/debt_calc.dart';
import '../contact_ledger/contact_ledger_screen.dart';
import '../overview/overview_state.dart';
import 'widgets/contact_form_sheet.dart';
import 'widgets/delete_contact_dialog.dart';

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

    return (
      debtCount: theirs.length,
      receivable: DebtCalc.totalReceivable(theirs, payments),
      payable: DebtCalc.totalPayable(theirs, payments),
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
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Sửa'),
              onTap: () => Navigator.of(sheetContext).pop(_RowAction.edit),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: sheetContext.scheme.error,
              ),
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
    final contacts = ref.watch(contactsProvider);
    final debts = ref.watch(debtsProvider);
    final payments = ref.watch(paymentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Sổ nợ')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => ContactFormSheet.show(context),
        tooltip: 'Thêm đối tác',
        child: const Icon(Icons.person_add_alt),
      ),
      body: contacts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppEmptyState(
          icon: Icons.error_outline,
          title: 'Không đọc được danh sách',
          message: '$error',
        ),
        data: (list) {
          if (list.isEmpty) {
            return AppEmptyState(
              icon: Icons.person_add_alt_outlined,
              title: 'Chưa có ai trong sổ',
              message: 'Thêm người đầu tiên để bắt đầu ghi nợ.',
              actionLabel: 'Thêm người đầu tiên',
              onAction: () => ContactFormSheet.show(context),
            );
          }

          final debtList = debts.valueOrNull ?? const [];
          final paymentList = payments.valueOrNull ?? const [];

          // Sorted once here rather than per row, so the O(n log n) stays out of
          // every row rebuild.
          final rows = [
            for (final contact in list)
              (
                contact: contact,
                totals: DebtCalc.contactTotals(
                  contact.id,
                  debtList,
                  paymentList,
                ),
                debtCount: debtList
                    .where((d) => d.contactId == contact.id)
                    .length,
              ),
          ]..sort((a, b) => b.totals.net.abs().compareTo(a.totals.net.abs()));

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) => _ContactRow(
              contact: rows[index].contact,
              totals: rows[index].totals,
              debtCount: rows[index].debtCount,
              // onLongPress, not onTap: tapping a row opens that person's ledger
              // (BF-OVW-02), and claiming onTap here would only have to be given
              // back one slice later.
              onLongPress: () =>
                  _showRowActions(context, ref, rows[index].contact),
              // The slot above was left for BF-OVW-02; this is it. The id is
              // passed, not the Contact — the ledger reads current data rather
              // than a snapshot taken at tap time.
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ContactLedgerScreen(contactId: rows[index].contact.id),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

enum _RowAction { edit, delete }

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.contact,
    required this.totals,
    required this.debtCount,
    this.onLongPress,
    this.onTap,
  });

  final Contact contact;
  final ContactTotals totals;

  /// Every debt of this contact, settled ones included.
  final int debtCount;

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

    return Card(
      child: InkWell(
        onLongPress: onLongPress,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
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
        ),
      ),
    );
  }
}
