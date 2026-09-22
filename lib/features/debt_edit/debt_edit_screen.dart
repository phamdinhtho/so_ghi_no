import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/debt_status_badge.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/debt.dart';
import '../../data/models/interest_terms.dart';
import '../../data/models/payment.dart';
import '../../providers/app_providers.dart';
import '../../utils/date_format.dart';
import '../../utils/debt_calc.dart';
import '../../utils/number_format.dart';
import '../debt_entry/debt_entry_screen.dart';
import '../debt_entry/debt_entry_validation.dart';
import '../debt_entry/widgets/amount_field.dart';
import '../debt_entry/widgets/date_field.dart';
import '../interest_core/interest_draft.dart';
import '../interest_core/interest_section.dart';
import 'widgets/delete_debt_dialog.dart';
import 'widgets/direction_lock_notice.dart';
import 'widgets/save_warnings_dialog.dart';
import '../../core/theme/app_icons.dart';

/// Sửa khoản nợ — the form that rewrites one row of `debts`, plus the delete
/// flow for it (`BF-DEBT-02`).
///
/// Four editable fields and no more: `principal`, `date`, `dueDate`, `note`
/// (Main Flow 4). `id`, `contactId`, `direction` and `createdAt` ride along
/// untouched inside `copyWith`, which is what makes REQ-2 free rather than
/// something to remember.
///
/// **Nothing derived is written.** `remaining` and `status` have no columns —
/// they are recomputed from the new principal and the existing payments
/// (`BR-18`, REQ-2.1). So "recalculate after saving" here means: write the new
/// principal and stop.
///
/// ### Why this reuses `debt_entry`'s widgets instead of its own form
///
/// The fields are the same fields, so a second form would mean a second
/// `principal > 0` check, a second thousands formatter and a second
/// `yyyy-MM-dd` comparison — two places to drift apart. This screen composes
/// `AmountField` + `DateField` and imports `debt_entry_validation.dart`
/// verbatim. The only thing duplicated is the `ListView` that stacks them; not
/// one rule is written twice. `DirectionPicker` is deliberately **not** reused —
/// see [DirectionLockNotice].
class DebtEditScreen extends ConsumerStatefulWidget {
  const DebtEditScreen({super.key, required this.debtId});

  /// Pushed with `Navigator.push(MaterialPageRoute(...))` from the debt detail
  /// screen (`BF-OVW-02`). The id, not the `Debt`: a snapshot passed in would go
  /// stale the moment a payment landed, and the screen would then save a
  /// principal computed against the wrong figures.
  final int debtId;

  @override
  ConsumerState<DebtEditScreen> createState() => _DebtEditScreenState();
}

class _DebtEditScreenState extends ConsumerState<DebtEditScreen> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final FocusNode _amountFocus = FocusNode();

  /// Whether the fields have been filled from the stored debt yet.
  ///
  /// The debt arrives asynchronously, so pre-filling happens on the first build
  /// that has data — before the `TextField`s are built, so writing to the
  /// controllers notifies nobody and cannot mark anything dirty mid-build. It
  /// runs exactly once on purpose: a later rebuild must never overwrite what the
  /// user has typed since.
  bool _primed = false;

  /// `yyyy-MM-dd`, from the stored debt. Required, never cleared (`BR-12`).
  String _date = '';

  /// `yyyy-MM-dd` or `null`. `null` means "không có hạn", a real answer that the
  /// form never fills in for the user (`BR-11`, REQ-5.2).
  String? _dueDate;

  /// The interest half of the form, primed from the stored terms — in the unit
  /// the user entered them (`BR-64`).
  InterestDraft _interest = const InterestDraft();

  /// [_dueDate] equals what the term would give, so it follows the term and the
  /// date when either changes (`REQ-2.3`). A due date that does not match is one
  /// the user typed, and is left alone (`REQ-2.4`).
  bool _dueFromTerm = false;

  bool _interestShowErrors = false;

  String? _amountError;

  bool _saving = false;

  /// Set the instant *this screen* deletes the debt it is showing.
  ///
  /// Without it the successful delete path would flash REQ-8's "khoản nợ đã bị
  /// xoá" notice on its way out: the debt really is gone, and the screen cannot
  /// otherwise tell "I just deleted it" from "someone else deleted it while I
  /// had the form open".
  bool _selfDeleted = false;

  /// Captured once so the pickers' bounds cannot shift mid-session.
  late final DateTime _today = todayDateOnly();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  void _prime(Debt debt) {
    if (_primed) return;
    _primed = true;
    // Through formatAmountInput, so the field opens grouped exactly the way it
    // would after typing — never `principal.toString()` raw.
    _amount.text = formatAmountInput(debt.principal.toString());
    _note.text = debt.note ?? '';
    _date = debt.date;
    _dueDate = debt.dueDate;
    _interest = InterestDraft.fromTerms(debt.interest);
    final months = debt.interest?.termMonths;
    _dueFromTerm =
        months != null && debt.dueDate == DebtCalc.termEnd(debt.date, months);
  }

  void _onInterestChanged(InterestDraft next) {
    setState(() {
      final sync = syncDueDate(
        before: _interest,
        after: next,
        date: _date,
        dueDate: _dueDate,
        fromTerm: _dueFromTerm,
      );
      _interest = next;
      _dueDate = sync.dueDate;
      _dueFromTerm = sync.fromTerm;
      if (!next.termMissing && next.advancedError(sync.dueDate) == null) {
        _interestShowErrors = false;
      }
    });
  }

  /// The debt already has a payment and its interest counts **from the due date**
  /// (`BR-59`): the start of the interest is that date, so it can be moved but not
  /// removed. Not clearing it here is the whole guard — the terms are locked, so no
  /// draft check would catch it, and a debt with such terms and no due date is one
  /// `DebtCalc.interestBalance` refuses to calculate (`AC-DEBT-04-57`).
  ///
  /// While the terms are still editable the user may clear it and is told on save.
  bool _dueDateMandatory(DebtDetailView view) =>
      view.payments.isNotEmpty &&
      view.debt.interest?.startsFrom == InterestStart.dueDate;

  String? get _dueDateWarning => dueDateBeforeDebtDate(_date, _dueDate)
      ? 'Hạn trả trước ngày phát sinh — có phải hai ngày bị nhập lẫn?'
      : null;

  /// True while the amount field holds a number that `BR-02` refuses.
  ///
  /// Separate from [_amountError] because an *empty* field and a field holding
  /// `0` need different follow-up copy: only the second one is the user trying
  /// to erase a debt by zeroing it (`EC-02`, REQ-3.1).
  bool get _amountIsNonPositive {
    final value = parseAmountInput(_amount.text);
    return value != null && value <= 0;
  }

  /// Every warning this edit should raise, as sentences, in one list.
  ///
  /// One list rather than a chain of dialogs: both rules can fire on the same
  /// save, and two boxes in a row teach the user to tap through (REQ-7.1).
  ///
  /// Both figures come from `DebtCalc` on a `copyWith`'d debt — the preview and
  /// the save therefore use the *same* function, and there is no `principal -
  /// paid` written anywhere on this screen (Rule 2).
  List<String> _warningsFor(Debt updated, List<Payment> payments) {
    final warnings = <String>[];

    final today = ref.read(currentDateProvider);
    final remaining = DebtCalc.remaining(updated, payments, today: today);
    if (remaining < 0) {
      // Not clamped, and said out loud as a negative number: the money is still
      // the user's and hiding it behind a `0` is how it goes missing (`BR-15`,
      // REQ-4.1). Exactly `0` is legal and common, so it raises nothing.
      final over = DebtCalc.overpayBy(updated, payments, 0, today: today);
      warnings.add(
        'Gốc mới thấp hơn tổng đã trả: số còn lại sẽ là '
        '${formatMoney(remaining)}, tức là trả dư ${formatMoney(over)}. '
        'Nếu thật ra bạn muốn sửa một lần trả thì sửa ở lần trả đó, không phải '
        'ở số gốc.',
      );
    }

    // `payments` is already scoped to this debt by `debtDetailProvider`.
    // Counting elements is not money arithmetic; the *total* above is, and that
    // is why it goes through DebtCalc.
    final earlier = payments
        .where((p) => p.date.compareTo(updated.date) < 0)
        .length;
    if (earlier > 0) {
      warnings.add(
        '$earlier lần trả có ngày trước ngày phát sinh mới '
        '(${formatDisplayDate(updated.date)}) — thứ tự thời gian sẽ vô lý. '
        'Vẫn lưu được nếu bạn sẽ sửa lần trả sau.',
      );
    }

    return warnings;
  }

  /// Validate inline → warn once → write the four fields → toast and close.
  Future<void> _save(DebtDetailView view) async {
    // `BR-02`, REQ-3. The rule itself is `debt_entry_validation`'s, imported
    // whole: a second copy of "principal must be positive" is the drift this
    // slice was told not to create. Shown inline at the field, never as a toast.
    final amountError = validateAmountInput(_amount.text);
    if (amountError != null) {
      setState(() => _amountError = amountError);
      _amountFocus.requestFocus();
      return;
    }

    // Locked once a payment exists (`REQ-3.1`): the stored terms are kept exactly,
    // whatever the draft holds. Otherwise the draft must be valid — a rate above
    // zero with no term is refused here, at the form (`REQ-2.1`).
    final locked = view.payments.isNotEmpty;
    if (!locked &&
        (_interest.rateInvalid ||
            _interest.termMissing ||
            _interest.advancedError(_dueDate) != null)) {
      setState(() => _interestShowErrors = true);
      return;
    }
    if (!locked && _interest.isOn) {
      final typed = parseAmountInput(_amount.text)!;
      if (typed > Van.maxDong) {
        setState(
          () =>
              _amountError = 'Khoản có lãi tối đa ${formatMoney(Van.maxDong)}',
        );
        _amountFocus.requestFocus();
        return;
      }
    }

    final note = _note.text.trim();
    final updated = view.debt.copyWith(
      interest: locked ? view.debt.interest : _interest.toTerms(),
      // `int` đồng, straight from the field (`BR-01`).
      principal: parseAmountInput(_amount.text)!,
      date: _date,
      // `null` passes through as `null` — removing a deadline is a real edit,
      // and it takes the debt out of every overdue list (`BR-11`, REQ-5).
      dueDate: _dueDate,
      note: note.isEmpty ? null : note,
    );

    final warnings = _warningsFor(updated, view.payments);
    if (warnings.isNotEmpty) {
      final proceed = await showSaveWarningsDialog(context, warnings: warnings);
      if (!mounted) return;
      // Backing out keeps every field exactly as typed (REQ-10).
      if (!proceed) return;
    }

    setState(() => _saving = true);
    try {
      // `edit`, not `update`: `AsyncNotifierBase` already declares `update`.
      await ref.read(debtsProvider.notifier).edit(updated);
      if (!mounted) return;
      AppToast.success(context, 'Đã lưu khoản nợ');
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      // `edit` is imperative, so this never lands in `AsyncValue.error` by
      // itself (Rule 9). The form stays open with everything the user typed.
      setState(() => _saving = false);
      AppToast.error(context, 'Không lưu được: $error');
    }
  }

  /// Confirm → delete (cascading to every payment) → leave the screen.
  ///
  /// [thenReenter] is `AF-02`: the direction was wrong, so the debt is deleted
  /// and the entry form opens for it to be written the right way round
  /// (REQ-1.2).
  Future<void> _delete(DebtDetailView view, {required bool thenReenter}) async {
    final debt = view.debt;
    // `debtDetailProvider` already filtered these to this debt, so the count is
    // the real number of payments about to be destroyed (REQ-6).
    final payments = view.payments;

    final confirmed = await showDeleteDebtDialog(
      context,
      debt: debt,
      contactName: view.contact.name,
      paymentCount: payments.length,
      paidTotal: DebtCalc.paid(debt, payments),
      thenReenter: thenReenter,
    );
    if (!mounted) return;
    if (!confirmed) return;

    setState(() => _selfDeleted = true);
    try {
      // Already invalidates `paymentsProvider`, so every total is right on the
      // next frame without a restart (REQ-6.2).
      await ref.read(debtsProvider.notifier).delete(debt.id);
      if (!mounted) return;
      AppToast.success(context, 'Đã xoá khoản nợ');
      if (thenReenter) {
        // pushReplacement, not push: going "back" to the edit form of a debt
        // that no longer exists is the dead end REQ-6.4 forbids.
        //
        // Pre-filled with everything **except the direction** (REQ-1.2). The
        // direction is precisely what the user came to change, so carrying it
        // over would hand back the wrong value — and pre-selecting any direction
        // would break `AC-DEBT-01-03` besides. See `DebtDraft`.
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => DebtEntryScreen(
              initial: (
                contactId: debt.contactId,
                principal: debt.principal,
                date: debt.date,
                dueDate: debt.dueDate,
                note: debt.note,
              ),
            ),
          ),
        );
      } else {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _selfDeleted = false);
      AppToast.error(context, 'Không xoá được: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watched, not read: this is the screen's only source of the debt, and a
    // `ref.read` of a provider nothing watches sits on `AsyncLoading` forever.
    // It also folds contacts + debts + payments and reports `AsyncData(null)`
    // the moment the debt (or its contact) is gone — REQ-8's detection, already
    // built.
    final detail = ref.watch(debtDetailProvider(widget.debtId));

    return detail.when(
      loading: () => _shell(const Center(child: CircularProgressIndicator())),
      error: (error, _) => _shell(
        AppEmptyState(
          icon: AppIcons.error,
          title: 'Không đọc được khoản nợ',
          message: '$error',
          actionLabel: 'Quay lại',
          onAction: () => Navigator.of(context).maybePop(),
        ),
      ),
      data: (view) {
        if (view == null) return _shell(_gone(context));
        _prime(view.debt);
        return _shell(_form(context, view), view: view);
      },
    );
  }

  Widget _shell(Widget body, {DebtDetailView? view}) {
    final current = view;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sửa khoản nợ'),
        actions: current == null
            ? null
            : [
                IconButton(
                  icon: const Icon(AppIcons.delete),
                  tooltip: 'Xoá khoản nợ',
                  onPressed: _saving
                      ? null
                      : () => _delete(current, thenReenter: false),
                ),
                TextButton(
                  onPressed: _saving ? null : () => _save(current),
                  child: const Text('Lưu'),
                ),
              ],
      ),
      body: body,
    );
  }

  /// The debt is not in the book any more.
  ///
  /// Two very different situations reach here, and they must not share copy:
  /// this screen just deleted it (normal, a pop is already on the way), or it
  /// disappeared elsewhere — its contact was deleted (`EC-07`, REQ-8). The
  /// second one gets a notice; the first one must not flash it.
  ///
  /// Neither shows an empty form: an empty form invites the user to re-enter a
  /// debt that was deliberately destroyed, which is exactly what `EC-07` bans.
  Widget _gone(BuildContext context) {
    if (_selfDeleted) return const SizedBox.shrink();
    return AppEmptyState(
      icon: AppIcons.delete,
      title: 'Khoản nợ này đã bị xoá',
      message:
          'Khoản nợ không còn trong sổ — có thể đối tác của nó đã bị xoá ở '
          'nơi khác. Không có gì được ghi lại.',
      actionLabel: 'Quay lại',
      onAction: () => Navigator.of(context).maybePop(),
    );
  }

  Widget _form(BuildContext context, DebtDetailView view) {
    final debt = view.debt;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          _StoredFigures(view: view),
          const SizedBox(height: AppSpacing.lg),
          // Replaces DirectionPicker outright. `BR-10` — the direction of an
          // existing debt is not editable, and a disabled picker would say so
          // without saying what to do instead (REQ-1.1, `AF-02`).
          DirectionLockNotice(
            direction: debt.direction,
            onFixDirection: () => _delete(view, thenReenter: true),
          ),
          const SizedBox(height: AppSpacing.lg),
          AmountField(
            controller: _amount,
            focusNode: _amountFocus,
            errorText: _amountError,
            // Revalidated per keystroke: `0` must be refused while the user is
            // still looking at the field (`EC-02`).
            onChanged: (value) =>
                setState(() => _amountError = validateAmountInput(value)),
          ),
          if (_amountIsNonPositive)
            _ZeroPrincipalHint(
              onDelete: () => _delete(view, thenReenter: false),
            ),
          const SizedBox(height: AppSpacing.lg),
          DateField(
            label: 'Ngày phát sinh *',
            value: _date,
            firstDate: DateTime(2000),
            lastDate: _today,
            initialPickerDate: _date,
            onChanged: (value) => setState(() {
              _date = value!;
              final sync = syncDueDateAfterDateChange(
                draft: _interest,
                date: _date,
                dueDate: _dueDate,
                fromTerm: _dueFromTerm,
              );
              _dueDate = sync.dueDate;
              _dueFromTerm = sync.fromTerm;
            }),
          ),
          const SizedBox(height: AppSpacing.lg),
          DateField(
            label: 'Hạn trả',
            value: _dueDate,
            emptyLabel: _dueDateMandatory(view) ? null : 'Không có hạn',
            // Clearing it is a real edit that takes the debt straight out of
            // every overdue list (`EC-04`, REQ-5) — except when the (locked)
            // interest counts from it: see [_dueDateMandatory].
            clearable: !_dueDateMandatory(view),
            firstDate: DateTime(2000),
            lastDate: DateTime(_today.year + 10, _today.month, _today.day),
            initialPickerDate: _date,
            warningText: _dueDateWarning,
            onChanged: (value) => setState(() {
              _dueDate = value;
              _dueFromTerm = false;
            }),
          ),
          const SizedBox(height: AppSpacing.lg),
          InterestSection(
            draft: _interest,
            onChanged: _onInterestChanged,
            principal: parseAmountInput(_amount.text),
            date: _date,
            dueDate: _dueDate,
            showErrors: _interestShowErrors,
            // `REQ-3.1`: a debt that already has a payment cannot change its
            // rate, unit, method — or the advanced options (compound, overdue
            // rate, start) — that would rewrite what each earlier payment was
            // applied to (`BR-59`, `AC-DEBT-04-58`).
            locked: view.payments.isNotEmpty,
            lockedReason:
                'Khoản này đã có lần trả nên không đổi được lãi suất hay cách tính, '
                'kể cả lãi kép, lãi quá hạn và mốc tính lãi. '
                'Muốn đổi thì xoá các lần trả trước, hoặc ghi một khoản mới.',
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _note,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Ghi chú'),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            // Never disabled while idle: a greyed-out button cannot say which
            // field is wrong, and the inline error can only appear if the tap
            // lands.
            onPressed: _saving ? null : () => _save(view),
            child: const Text('Lưu thay đổi'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.scheme.error),
            onPressed: _saving ? null : () => _delete(view, thenReenter: false),
            child: const Text('Xoá khoản nợ'),
          ),
        ],
      ),
    );
  }
}

/// What the book currently holds for this debt, before any edit.
///
/// Every number is read off `DebtFigures`, which `debtDetailProvider` already
/// computed in one pass — there is no arithmetic in this `build()` (Rule 2).
/// It earns its space by showing the user what they are about to change: a
/// principal edit means something different on a debt that is already
/// half-repaid.
class _StoredFigures extends StatelessWidget {
  const _StoredFigures({required this.view});

  final DebtDetailView view;

  @override
  Widget build(BuildContext context) {
    final figures = view.figures;
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Đang lưu trong sổ · ${view.contact.name}',
          style: context.text.labelLarge?.copyWith(
            color: colors.onSurfaceMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            MoneyText(
              amount: view.debt.principal,
              direction: view.debt.direction,
              size: MoneySize.large,
            ),
            const SizedBox(width: AppSpacing.md),
            Flexible(
              child: DebtStatusBadge(
                status: figures.status,
                isOverdue: figures.isOverdue,
                daysOverdue: figures.daysOverdue,
                isDueSoon: figures.isDueSoon,
                daysUntilDue: figures.daysUntilDue,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Đã trả ${formatMoney(figures.paid)} · còn lại '
          '${formatMoney(figures.remaining)}',
          style: context.text.bodyMedium?.copyWith(
            color: colors.onSurfaceMuted,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// The follow-up line under a rejected `0` (or blank-zero) principal.
///
/// `validateAmountInput` already said *why* it was refused, in the field's own
/// `errorText`. This says what to do instead, and it deliberately does **not**
/// offer lowering the principal as a way to retire a debt: a 0đ debt is garbage
/// that still shows up in every list and every count (`EC-02`, REQ-3.1).
///
/// A separate line rather than a longer `errorText`: `InputDecoration` renders
/// one line of error text and ellipsises the rest, so the sentence that points
/// at the fix would be the half that got cut off.
class _ZeroPrincipalHint extends StatelessWidget {
  const _ZeroPrincipalHint({required this.onDelete});

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, left: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Một khoản nợ 0 đồng vẫn hiện trong mọi danh sách. Muốn bỏ khoản '
            'này thì xoá nó.',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceMuted,
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.scheme.error),
            onPressed: onDelete,
            child: const Text('Xoá khoản nợ này'),
          ),
        ],
      ),
    );
  }
}
