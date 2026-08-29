import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_section_header.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../providers/app_providers.dart';
import '../contacts/widgets/contact_form_sheet.dart';
import 'debt_detail_screen.dart';
import 'widgets/contact_balance_header.dart';
import 'widgets/debt_line_row.dart';
import '../../core/theme/app_icons.dart';

/// One contact's ledger: their net balance, both component totals when they owe
/// in both directions, and every debt they have — outstanding first, settled
/// after.
///
/// Takes a **`contactId`**, never a `Contact`. Holding the object would hold a
/// snapshot that goes stale the moment the name is edited somewhere else, and
/// the balance under it would be computed from data this screen no longer
/// watches.
///
/// Settled debts are listed, not hidden behind a filter. Being able to show
/// "I already paid you, on this date" is the reason this app exists instead of a
/// notes app (`AF-02`).
class ContactLedgerScreen extends ConsumerStatefulWidget {
  const ContactLedgerScreen({super.key, required this.contactId});

  final int contactId;

  @override
  ConsumerState<ContactLedgerScreen> createState() =>
      _ContactLedgerScreenState();
}

class _ContactLedgerScreenState extends ConsumerState<ContactLedgerScreen> {
  /// Set once a pop has been scheduled, so two paths into [_leaveIfGone] can
  /// never queue two pops for the same disappearance.
  bool _leaving = false;

  /// Leaves the screen when the contact no longer exists (`EC-08`).
  ///
  /// Only `AsyncData(null)` counts as deleted. `AsyncLoading` and `AsyncError`
  /// deliberately do not: a slow read or a failed one is not a deletion, and
  /// popping on either would throw the user out of a screen that was about to
  /// work.
  void _leaveIfGone(AsyncValue<ContactLedgerView?> value) {
    if (_leaving) return;
    if (value is! AsyncData<ContactLedgerView?> || value.value != null) return;

    _leaving = true;
    // Never `pop` during `build`. The single frame before the pop renders a
    // neutral empty state — never a balance for someone who no longer exists.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.pop();
    });
  }

  void _openDebt(int debtId) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => DebtDetailScreen(debtId: debtId)),
  );

  /// Flattens the ledger into one list so a single `ListView.builder` can build
  /// rows lazily. Ordering elements is not money arithmetic — every figure in
  /// here was computed once, in the provider.
  List<_LedgerItem> _items(ContactLedgerView view) => [
    _BalanceItem(view),
    if (view.outstanding.isNotEmpty)
      _SectionItem('Còn nợ · ${view.outstanding.length} khoản'),
    ...view.outstanding.map(_DebtItem.new),
    if (view.settled.isNotEmpty)
      _SectionItem('Đã tất toán · ${view.settled.length} khoản'),
    ...view.settled.map(_DebtItem.new),
  ];

  @override
  Widget build(BuildContext context) {
    final ledger = ref.watch(contactLedgerProvider(widget.contactId));

    // Catches a deletion that happens *while* this screen is open. The
    // `data == null` branch below catches the other case — already gone on the
    // first frame — because `ref.listen` does not fire for the initial value.
    ref.listen<AsyncValue<ContactLedgerView?>>(
      contactLedgerProvider(widget.contactId),
      (previous, next) => _leaveIfGone(next),
    );

    final contact = ledger.valueOrNull?.contact;

    return Scaffold(
      appBar: AppBar(
        // Ellipsis set explicitly rather than trusting the AppBar's default: a
        // long name must be cut, not allowed to shove anything else around.
        title: Text(
          contact?.name ?? 'Sổ của đối tác',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        // Editing the contact was reachable only by long-pressing their row on
        // Sổ nợ — a gesture nothing hints at. When `BF-CT-01` shipped, `onTap`
        // was still free and deliberately reserved for this screen; once this
        // screen landed and took `onTap`, renaming someone became invisible.
        // Tapping a person is the natural gesture, so the action belongs here,
        // where you already are when looking at them.
        actions: [
          if (contact != null)
            IconButton(
              onPressed: () => ContactFormSheet.show(context, initial: contact),
              icon: const Icon(AppIcons.edit),
              tooltip: 'Sửa đối tác',
            ),
        ],
      ),
      body: ledger.when(
        // Loading is its own state. A spinner and "nothing here" are two
        // different answers, and showing a total built on a payment list that
        // has not loaded yet would report every debt as fully unpaid.
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppEmptyState(
          icon: AppIcons.error,
          title: 'Không đọc được sổ của người này',
          message: '$error',
        ),
        data: (view) {
          if (view == null) {
            _leaveIfGone(ledger);
            return const AppEmptyState(
              icon: AppIcons.contactMissing,
              title: 'Đối tác không còn trong sổ',
            );
          }

          if (view.outstanding.isEmpty && view.settled.isEmpty) {
            // Wording of its own, naming this person. Reusing the book-wide
            // "Chưa có ai trong sổ" here would tell someone whose contact list
            // is full that the book is empty.
            return AppEmptyState(
              icon: AppIcons.addNote,
              title: 'Chưa có khoản nợ nào với ${view.contact.name}',
              message:
                  'Ghi khoản nợ đầu tiên cho ${view.contact.name} để bắt đầu '
                  'theo dõi.',
            );
          }

          final items = _items(view);

          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            itemCount: items.length,
            itemBuilder: (context, index) => switch (items[index]) {
              _BalanceItem(view: final data) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: ContactBalanceHeader(
                  contact: data.contact,
                  totals: data.totals,
                  debtCount: data.outstanding.length + data.settled.length,
                  settledCount: data.settled.length,
                ),
              ),
              _SectionItem(:final label) => AppSectionHeader(
                label,
                // The list already supplies the horizontal gutter, so this one
                // only contributes the vertical rhythm.
                padding: const EdgeInsets.only(
                  top: AppSpacing.md,
                  bottom: AppSpacing.sm,
                ),
              ),
              _DebtItem(:final line) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: DebtLineRow(
                  line: line,
                  onTap: () => _openDebt(line.debt.id),
                ),
              ),
            },
          );
        },
      ),
    );
  }
}

/// One row of the flattened ledger list.
sealed class _LedgerItem {
  const _LedgerItem();
}

final class _BalanceItem extends _LedgerItem {
  const _BalanceItem(this.view);

  final ContactLedgerView view;
}

final class _SectionItem extends _LedgerItem {
  const _SectionItem(this.label);

  final String label;
}

final class _DebtItem extends _LedgerItem {
  const _DebtItem(this.line);

  final DebtLine line;
}
