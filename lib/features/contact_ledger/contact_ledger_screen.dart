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
import '../delete_settled/delete_selection_bar.dart';
import '../delete_settled/delete_settled_action.dart';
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

  /// Whether "chọn để xoá" is on — picking settled debts to delete
  /// (`BF-DEBT-05`).
  ///
  /// Widget state, **unlike** settle mode's app-scoped providers, on purpose.
  /// Settle mode is shared because two screens tick the same debts; this mode
  /// exists on one screen, one contact at a time. A shared provider would carry
  /// ticks from one person's book into the next — the same reason
  /// [_settledExpanded] lives here — and leaving the screen dropping every tick
  /// (REQ-5) comes for free when the State goes away.
  bool _deleting = false;

  /// Settled debts ticked for deletion, by id — a request, not a decision.
  ///
  /// Never read raw: `build` intersects it with the ids currently in
  /// `view.settled`, so a debt that stops being done drops out of the count and
  /// the ticks by itself, and `planDeleteSettled` checks everything again before
  /// anything is written (REQ-6.3).
  Set<int> _deleteTicked = const {};

  /// Closes the group — and drops any delete selection — when this same State
  /// is handed a different contact.
  ///
  /// Navigation today always pushes a fresh route, so a new State and a closed
  /// group come for free. But if Flutter ever reuses this State for another
  /// `contactId`, "open" would silently carry over into someone else's book —
  /// the very thing keeping this flag out of a shared provider was meant to stop.
  /// For ticks, carrying over would be worse: they would point at another
  /// person's debts.
  @override
  void didUpdateWidget(covariant ContactLedgerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contactId != widget.contactId) {
      _settledExpanded = false;
      _deleting = false;
      _deleteTicked = const {};
    }
  }

  /// Enters "chọn để xoá" from a clean slate, with the settled group open so
  /// nothing can be ticked out of sight (REQ-2, `AC-DEBT-05-15`).
  ///
  /// The group is left open on exit as well: folding it back would hide the rows
  /// the user was just looking at.
  void _enterDelete() => setState(() {
    _deleting = true;
    _deleteTicked = const {};
    _settledExpanded = true;
  });

  /// Leaves the mode without deleting anything (REQ-5, `AC-DEBT-05-13`).
  void _exitDelete() => setState(() {
    _deleting = false;
    _deleteTicked = const {};
  });

  void _toggleDeleteTick(int debtId) => setState(() {
    final next = {..._deleteTicked};
    if (!next.remove(debtId)) next.add(debtId);
    _deleteTicked = next;
  });

  /// "Chọn tất cả" / "Bỏ chọn tất cả" over exactly this contact's settled debts
  /// (REQ-3.1).
  void _toggleDeleteAll(Set<int> settledIds, Set<int> ticked) => setState(() {
    _deleteTicked = ticked.length == settledIds.length
        ? const {}
        : {...settledIds};
  });

  /// Confirms and deletes; the mode ends only when something was deleted.
  ///
  /// On `kept` — cancelled, failed, nothing left — mode and ticks stay, so the
  /// user can adjust or retry (REQ-8, REQ-9.1). When the contact went too, this
  /// screen is already on its way out through [_leaveIfGone].
  Future<void> _runDelete(Contact contact, Set<int> ticked) async {
    final outcome = await runDeleteSettled(
      context,
      ref,
      contact: contact,
      ticked: ticked,
    );
    if (!mounted) return;
    if (outcome == DeleteSettledOutcome.deleted) _exitDelete();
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
    ...view.outstanding.map(
      (line) => _DebtItem(line, selectable: true, deletable: false),
    ),
    // `BF-OVW-05` REQ-9.1 — overpaid debts get a section of their own that never
    // folds. A negative remaining is money still hanging between two people
    // (`BR-15`); it belongs in plain sight, and it is not "còn nợ" either.
    if (view.overpaid.isNotEmpty)
      _SectionItem('Trả dư · ${view.overpaid.length} khoản'),
    // `selectable: false` — a finished debt has nothing left to settle, so it
    // gets no checkbox (`REQ-6`, `AC-PAY-02-03`). Taken from which section the
    // provider put it in rather than re-deciding `status` here.
    // `deletable: false` too — an overpaid debt still has money hanging on it,
    // so it never joins a bulk delete (`BR-49`, `AC-DEBT-05-02`).
    ...view.overpaid.map(
      (line) => _DebtItem(line, selectable: false, deletable: false),
    ),
    // Counts `settled` only — the overpaid ones are not folded away, so they
    // must not be counted as if they were.
    if (view.settled.isNotEmpty) _CollapseItem(view.settled.length),
    // Forced open while picking: a ticked row folded out of sight is a row
    // about to be deleted that the user cannot see (`AC-DEBT-05-15`).
    if (_settledExpanded || _deleting)
      ...view.settled.map(
        (line) => _DebtItem(line, selectable: false, deletable: true),
      ),
  ];

  /// One debt row, in whichever picking mode is on.
  ///
  /// In a picking mode the whole row is a tick target, not a link: navigating to
  /// the debt detail would abandon every tick made so far. A row the mode cannot
  /// tick keeps opening normally. From an outstanding debt's detail nothing can
  /// reach a ticked settled one, so this does not open a way round the delete
  /// plan (`EC-09`).
  ///
  /// At most one of [tickForSettle] and [tickForDelete] is ever true: the two
  /// modes exclude each other, and no debt is both outstanding and done.
  Widget _debtRow(
    DebtLine line, {
    required bool tickForSettle,
    required bool tickForDelete,
    required Set<int> settleSelection,
    required Set<int> deleteTicked,
  }) {
    final id = line.debt.id;
    return DebtLineRow(
      line: line,
      onTap: tickForSettle
          ? () => toggleSettleSelection(ref, [id])
          : tickForDelete
          ? () => _toggleDeleteTick(id)
          : () => _openDebt(id),
      showCheckbox: tickForSettle || tickForDelete,
      isChecked: tickForDelete
          ? deleteTicked.contains(id)
          : settleSelection.contains(id),
      onCheck: tickForSettle
          ? (_) => toggleSettleSelection(ref, [id])
          : tickForDelete
          ? (_) => _toggleDeleteTick(id)
          : null,
    );
  }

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

    // The delete ticks that still mean something: ids no longer in the settled
    // group — deleted, reopened — fall out here, before they reach a count, a
    // checkbox or the action (REQ-6.3). Set membership, not money.
    final settledIds = {
      for (final line in ledger.valueOrNull?.settled ?? const <DebtLine>[])
        line.debt.id,
    };
    final deleteTicked = _deleteTicked.intersection(settledIds);

    return PopScope(
      // Back exits the mode instead of the screen — the behaviour every
      // multi-select list has, and the one that keeps a stray back-swipe from
      // silently discarding a long selection (REQ-4; `BF-DEBT-05` REQ-5.1).
      canPop: !selecting && !_deleting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_deleting) {
          _exitDelete();
        } else {
          exitSettleMode(ref);
        }
      },
      child: _buildScaffold(
        context,
        ledger: ledger,
        contact: contact,
        selecting: selecting,
        selection: selection,
        totals: totals,
        canSettle: canSettle,
        settledIds: settledIds,
        deleteTicked: deleteTicked,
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
    required Set<int> settledIds,
    required Set<int> deleteTicked,
  }) {
    return Scaffold(
      bottomNavigationBar: selecting
          ? SettleSelectionBar(
              selectedCount: totals.count,
              total: totals.net,
              onSettle: () => runSettleSelected(context, ref),
            )
          : _deleting && contact != null
          ? DeleteSelectionBar(
              selectedCount: deleteTicked.length,
              allSelected:
                  settledIds.isNotEmpty &&
                  deleteTicked.length == settledIds.length,
              onToggleAll: () => _toggleDeleteAll(settledIds, deleteTicked),
              onDelete: () => _runDelete(contact, deleteTicked),
            )
          : null,
      // `AF-03`: the shortest path to "ghi thêm một khoản cho người này" — the
      // user is usually standing next to them when this screen is open. Hidden
      // until the contact has loaded (a form for nobody is worse than no form)
      // and while picking debts to settle (it would sit on the settle bar, and
      // nobody records a new debt halfway through ticking old ones).
      floatingActionButton: contact != null && !selecting && !_deleting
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
          if (contact != null && !selecting && !_deleting)
            IconButton(
              onPressed: () => ContactFormSheet.show(context, initial: contact),
              icon: const Icon(AppIcons.edit),
              tooltip: 'Sửa đối tác',
            ),
          // The two picking modes never overlap: a row with a checkbox must
          // mean one thing, and getting it wrong here deletes data
          // (`BF-DEBT-05` REQ-4, `AC-DEBT-05-16`).
          if (canSettle && !_deleting)
            SettleBar(
              selectedCount: totals.count,
              onToggleMode: () => toggleSettleMode(ref),
              onSettle: () => runSettleSelected(context, ref),
            ),
          if (_deleting)
            TextButton(onPressed: _exitDelete, child: const Text('Xong')),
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
              // While picking, the group cannot fold: a plain header instead of
              // a toggle that would either do nothing (a broken button) or hide
              // ticked rows (`AC-DEBT-05-15`).
              _CollapseItem(:final count) when _deleting => AppSectionHeader(
                'Đã tất toán · $count khoản',
                padding: const EdgeInsets.only(
                  top: AppSpacing.md,
                  bottom: AppSpacing.sm,
                ),
              ),
              // The entry sits beside the group it acts on, not in the app
              // bar: the bar already holds the name, "Sửa đối tác" and "Chọn để
              // tất toán". A sibling of the header, not a child — the header
              // wraps itself in `excludeSemantics`, which would hide a nested
              // button from TalkBack.
              _CollapseItem(:final count) => Row(
                children: [
                  Expanded(
                    child: AppCollapseHeader(
                      label: 'Đã tất toán · $count khoản',
                      expanded: _settledExpanded,
                      onToggle: () =>
                          setState(() => _settledExpanded = !_settledExpanded),
                    ),
                  ),
                  if (!selecting)
                    TextButton.icon(
                      onPressed: _enterDelete,
                      icon: const Icon(AppIcons.delete),
                      label: const Text('Chọn để xoá'),
                    ),
                ],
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
              _DebtItem(:final line, :final selectable, :final deletable) =>
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _debtRow(
                    line,
                    tickForSettle: selecting && selectable,
                    tickForDelete: _deleting && deletable,
                    settleSelection: selection,
                    deleteTicked: deleteTicked,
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
  const _DebtItem(
    this.line, {
    required this.selectable,
    required this.deletable,
  });

  final DebtLine line;

  /// Whether settle mode may tick this row — true for outstanding debts only.
  final bool selectable;

  /// Whether "chọn để xoá" may tick this row — true for finished debts only,
  /// never overpaid ones (`BF-DEBT-05`, `BR-49`). Never true together with
  /// [selectable].
  final bool deletable;
}
