import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_collapse_header.dart';
import '../../core/widgets/app_section_header.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../data/models/contact.dart';
import '../../providers/app_providers.dart';
import '../all_settle/settle_action.dart';
import '../all_settle/settle_bar.dart';
import '../all_settle/settle_selection_bar.dart';
import '../contacts/widgets/contact_form_sheet.dart';
import '../debt_entry/debt_entry_screen.dart';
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
/// notes app (`AF-02`). Since `BF-OVW-05` they are *folded* under one counted row
/// that opens in a tap — tidied, never removed, and overpaid ones never folded.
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

  /// Whether the "Đã tất toán" group is open — `BF-OVW-05`, `BR-47`.
  ///
  /// Widget state, not a provider, on purpose. There is one of these screens per
  /// contact, and an app-scoped flag would carry "open" out of one person's book
  /// into the next one opened. Starts closed every time the screen is built, and
  /// so on every launch (`REQ-5`).
  bool _settledExpanded = false;

  /// Closes the group when this same State is handed a different contact.
  ///
  /// Navigation today always pushes a fresh route, so a new State and a closed
  /// group come for free. But if Flutter ever reuses this State for another
  /// `contactId`, "open" would silently carry over into someone else's book —
  /// the very thing keeping this flag out of a shared provider was meant to stop.
  @override
  void didUpdateWidget(covariant ContactLedgerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contactId != widget.contactId) _settledExpanded = false;
  }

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

  /// `AF-03` — records a new debt for **this** person without leaving their
  /// ledger to pick them again. The form is the ordinary `BF-DEBT-01` form with
  /// only the contact pre-filled; direction is deliberately left blank
  /// (`AC-DEBT-01-03`), and the date defaults to today as usual.
  ///
  /// Only the contact id travels, never the `Contact` — the form resolves it
  /// against the live list, so a person deleted in between is reported by the
  /// form (`BF-DEBT-01` `EC-07`) rather than silently written against.
  void _recordDebt() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DebtEntryScreen(
        initial: (
          contactId: widget.contactId,
          principal: null,
          date: null,
          dueDate: null,
          note: null,
        ),
      ),
    ),
  );

  /// Flattens the ledger into one list so a single `ListView.builder` can build
  /// rows lazily. Ordering elements is not money arithmetic — every figure in
  /// here was computed once, in the provider.
  List<_LedgerItem> _items(ContactLedgerView view) => [
    _BalanceItem(view),
    if (view.outstanding.isNotEmpty)
      _SectionItem('Còn nợ · ${view.outstanding.length} khoản'),
    ...view.outstanding.map((line) => _DebtItem(line, selectable: true)),
    // `BF-OVW-05` REQ-9.1 — overpaid debts get a section of their own that never
    // folds. A negative remaining is money still hanging between two people
    // (`BR-15`); it belongs in plain sight, and it is not "còn nợ" either.
    if (view.overpaid.isNotEmpty)
      _SectionItem('Trả dư · ${view.overpaid.length} khoản'),
    // `selectable: false` — a finished debt has nothing left to settle, so it
    // gets no checkbox (`REQ-6`, `AC-PAY-02-03`). Taken from which section the
    // provider put it in rather than re-deciding `status` here.
    ...view.overpaid.map((line) => _DebtItem(line, selectable: false)),
    // Counts `settled` only — the overpaid ones are not folded away, so they
    // must not be counted as if they were.
    if (view.settled.isNotEmpty) _CollapseItem(view.settled.length),
    if (_settledExpanded)
      ...view.settled.map((line) => _DebtItem(line, selectable: false)),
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
    final selecting = ref.watch(settleSelectionModeProvider);
    final selection = ref.watch(settleSelectionProvider);
    final totals = ref.watch(settleTotalsProvider);
    // Nothing outstanding means nothing to settle, so the entry point is not
    // offered at all — a "Chọn để tất toán" button over a fully settled ledger
    // leads to a mode where every row refuses to be ticked.
    final canSettle = ledger.valueOrNull?.outstanding.isNotEmpty ?? false;

    return PopScope(
      // Back exits the mode instead of the screen — the behaviour every
      // multi-select list has, and the one that keeps a stray back-swipe from
      // silently discarding a long selection (REQ-4).
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) exitSettleMode(ref);
      },
      child: _buildScaffold(
        context,
        ledger: ledger,
        contact: contact,
        selecting: selecting,
        selection: selection,
        totals: totals,
        canSettle: canSettle,
      ),
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    required AsyncValue<ContactLedgerView?> ledger,
    required Contact? contact,
    required bool selecting,
    required Set<int> selection,
    required SettleTotals totals,
    required bool canSettle,
  }) {
    return Scaffold(
      bottomNavigationBar: selecting
          ? SettleSelectionBar(
              selectedCount: totals.count,
              total: totals.net,
              onSettle: () => runSettleSelected(context, ref),
            )
          : null,
      // `AF-03`: the shortest path to "ghi thêm một khoản cho người này" — the
      // user is usually standing next to them when this screen is open. Hidden
      // until the contact has loaded (a form for nobody is worse than no form)
      // and while picking debts to settle (it would sit on the settle bar, and
      // nobody records a new debt halfway through ticking old ones).
      floatingActionButton: contact != null && !selecting
          ? FloatingActionButton.extended(
              onPressed: _recordDebt,
              tooltip: 'Ghi khoản nợ cho người này',
              icon: const Icon(AppIcons.add),
              label: const Text('Ghi nợ'),
            )
          : null,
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
          // Hidden while picking: the settle bar needs the width, and renaming
          // someone is not an action anyone reaches for mid-selection.
          if (contact != null && !selecting)
            IconButton(
              onPressed: () => ContactFormSheet.show(context, initial: contact),
              icon: const Icon(AppIcons.edit),
              tooltip: 'Sửa đối tác',
            ),
          if (canSettle)
            SettleBar(
              selectedCount: totals.count,
              onToggleMode: () => toggleSettleMode(ref),
              onSettle: () => runSettleSelected(context, ref),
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

          // All three groups: someone whose only debt was overpaid has a debt,
          // and must not be told they have none (`BF-OVW-05`).
          if (view.outstanding.isEmpty &&
              view.overpaid.isEmpty &&
              view.settled.isEmpty) {
            // Wording of its own, naming this person. Reusing the book-wide
            // "Chưa có ai trong sổ" here would tell someone whose contact list
            // is full that the book is empty.
            return AppEmptyState(
              icon: AppIcons.addNote,
              title: 'Chưa có khoản nợ nào với ${view.contact.name}',
              message:
                  'Ghi khoản nợ đầu tiên cho ${view.contact.name} để bắt đầu '
                  'theo dõi.',
              // The slot this state left open on purpose until `BF-DEBT-01`
              // shipped (`REQ-11`) — same action as the FAB, placed where the
              // eye already is on an empty screen.
              actionLabel: 'Ghi khoản nợ',
              onAction: _recordDebt,
            );
          }

          final items = _items(view);

          return ListView.builder(
            // Extra room at the bottom so the extended FAB never covers the
            // last settled row — a row you cannot tap is a debt you cannot open.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenH,
              AppSpacing.screenH,
              AppSpacing.screenH,
              AppSpacing.screenH + AppSpacing.fabClearance,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => switch (items[index]) {
              _BalanceItem(view: final data) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: ContactBalanceHeader(
                  contact: data.contact,
                  totals: data.totals,
                  debtCount:
                      data.outstanding.length +
                      data.overpaid.length +
                      data.settled.length,
                  // "N khoản đã tất toán vẫn còn trong sổ" — an overpaid debt IS
                  // settled; splitting it into its own list (`BF-OVW-05`) must
                  // not quietly lower this number.
                  settledCount: data.settled.length + data.overpaid.length,
                ),
              ),
              _CollapseItem(:final count) => AppCollapseHeader(
                label: 'Đã tất toán · $count khoản',
                expanded: _settledExpanded,
                onToggle: () =>
                    setState(() => _settledExpanded = !_settledExpanded),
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
              _DebtItem(:final line, :final selectable) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: DebtLineRow(
                  line: line,
                  // In settle mode the whole row is a tick target, not a link:
                  // navigating to the debt detail here would abandon every tick
                  // made so far. A settled row keeps opening normally — it is
                  // not part of the selection either way.
                  onTap: selecting && selectable
                      ? () => toggleSettleSelection(ref, [line.debt.id])
                      : () => _openDebt(line.debt.id),
                  showCheckbox: selecting && selectable,
                  isChecked: selection.contains(line.debt.id),
                  onCheck: selecting && selectable
                      ? (_) => toggleSettleSelection(ref, [line.debt.id])
                      : null,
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

/// The counted, tappable row the finished debts fold under — `BF-OVW-05`.
final class _CollapseItem extends _LedgerItem {
  const _CollapseItem(this.count);

  final int count;
}

final class _DebtItem extends _LedgerItem {
  const _DebtItem(this.line, {required this.selectable});

  final DebtLine line;

  /// Whether settle mode may tick this row — true for outstanding debts only.
  final bool selectable;
}
