import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_toast.dart';
import '../../data/models/debt_direction.dart';
import '../../data/models/payment.dart';
import '../../providers/app_providers.dart';
import '../../utils/date_format.dart';
import '../interest_core/interest_breakdown.dart';
import '../../utils/debt_calc.dart';
import '../../utils/number_format.dart';
import '../debt_entry/debt_entry_validation.dart';
import '../debt_entry/widgets/amount_field.dart';
import '../debt_entry/widgets/date_field.dart';
import 'widgets/debt_balance_header.dart';
import 'widgets/delete_payment_dialog.dart';
import 'widgets/payment_history_list.dart';
import 'widgets/payment_warning_dialog.dart';
import '../../core/theme/app_icons.dart';

/// Ghi lần trả — the whole write-and-delete path for one debt's payments
/// (`BF-PAY-01`).
///
/// Takes a **`debtId`**, never a `Debt`: the amount field is pre-filled with the
/// remaining balance, and a snapshot passed in would pre-fill from figures that
/// were true when the sheet was opened. It watches `debtDetailProvider`, which
/// folds contacts + debts + payments, recomputes on every write, and reports
/// `AsyncData(null)` the moment the debt is gone — `EC-06`'s first line of
/// defence, already built.
///
/// ### Why the payment history lives in this sheet
///
/// `AF-04` (delete a payment) needs somewhere to tap, and it needs the same
/// `DebtCalc` preview the save path uses. Keeping the list here puts the write,
/// the delete and their shared balance figures in one widget instead of
/// spreading one flow across two screens. The debt detail screen renders
/// payments read-only; this sheet is where they are written and removed.
///
/// ### Why the amount field and date field come from `debt_entry`
///
/// `AmountField` already owns the digits-only filter, the 15-digit cap and the
/// thousands formatter, and `DateField` already owns "`yyyy-MM-dd` in,
/// `dd/MM/yyyy` out" (Rule 12). Rebuilding either here would be a second copy
/// of a rule, which is the drift Rule 2 exists to prevent. The *validation*
/// comes from `debt_entry_validation.dart` verbatim for the same reason —
/// `BR-02` ("số tiền phải dương") is one rule, not one per form. Same move
/// `debt_edit` already makes.
class PaymentFormSheet extends ConsumerStatefulWidget {
  const PaymentFormSheet({super.key, required this.debtId});

  final int debtId;

  @override
  ConsumerState<PaymentFormSheet> createState() => _PaymentFormSheetState();
}

/// Opens [PaymentFormSheet]. Completes with `true` when a payment was written.
///
/// A modal bottom sheet, not a pushed route: three fields over a balance the
/// user is already looking at do not earn a whole screen, and the sheet keeps
/// the debt visible behind it.
Future<bool?> openPaymentFormSheet(BuildContext context, int debtId) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => PaymentFormSheet(debtId: debtId),
  );
}

class _PaymentFormSheetState extends ConsumerState<PaymentFormSheet> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final FocusNode _amountFocus = FocusNode();

  /// `yyyy-MM-dd`. Today by default (Main Flow 5) — and a future date is a legal
  /// choice that counts immediately, with no warning (`EC-05`,
  /// `AC-PAY-01-11`).
  ///
  /// Seeded from the clock only as a fallback; [_prime] replaces it with the
  /// **watched** `currentDateProvider` value on the first loaded frame. A sheet
  /// opened from an app left running past midnight would otherwise default to
  /// yesterday.
  String _date = toStorageDate(todayDateOnly());

  String? _amountError;
  bool _busy = false;
  bool _primed = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  /// Pre-fills the amount once, on the first frame the figures are loaded.
  ///
  /// Paying off the rest is the common case, so the remaining balance is the
  /// right default (`AC-PAY-01-08`, REQ-2) — and it stays editable, because it
  /// is only a default.
  ///
  /// When nothing is outstanding the field opens **empty** (REQ-2.1): a `0`
  /// would be an amount `BR-02` refuses, and a negative one an amount that
  /// cannot exist. `DebtBalanceHeader` says *đã tất toán* instead, which is
  /// `AF-02`'s "nói rõ trước khi cho ghi tiếp" (`AC-PAY-01-09`).
  void _prime(DebtFigures figures, DateTime today) {
    if (_primed) return;
    _primed = true;
    _date = toStorageDate(today);
    if (figures.remaining <= 0) return;
    // Through formatAmountInput, so it opens grouped exactly as it would after
    // typing — never `remaining.toString()` raw.
    _amount.text = formatAmountInput(figures.remaining.toString());
  }

  /// Every warning this payment raises, as sentences, in one list.
  ///
  /// Both figures come from `DebtCalc`, so the sentence and the row that lands
  /// in the database are computed by the same function — there is no
  /// `principal - paid` written anywhere on this sheet (Rule 2).
  ///
  /// Deliberately **absent**: late payment (`BR-16`, `AC-PAY-01-05`) and a
  /// future date (`EC-05`, `AC-PAY-01-11`). Both are legal and unremarkable, and
  /// warning on them would train the user to dismiss the one that matters.
  /// Written down so a later review does not "fix" the omission.
  List<String> _warningsFor(
    DebtDetailView view,
    int amount,
    String currencySymbol,
  ) {
    final warnings = <String>[];

    // What the payment lands on depends on the date it is dated, for a debt with
    // interest (`BF-DEBT-04`) — not on the day the sheet happens to be open.
    final asOf = parseStorageDate(_date);
    final over = DebtCalc.overpayBy(
      view.debt,
      view.payments,
      amount,
      today: asOf,
    );
    if (over > 0) {
      final after = DebtCalc.remainingAfter(
        view.debt,
        view.payments,
        amount,
        today: asOf,
      );
      // The overshoot **as a number**, plus the resulting negative remaining.
      // Overpaying is allowed (`BR-15`); what is not allowed is quietly dropping
      // the excess, so both figures are said out loud (`AC-PAY-01-03`, REQ-6).
      warnings.add(
        'Số tiền vượt số còn lại '
        '${formatMoney(over, currencySymbol: currencySymbol)}. Khoản nợ sẽ '
        'thành đã tất toán với số còn lại '
        '${formatMoney(after, currencySymbol: currencySymbol)} — phần dư được '
        'giữ lại, không bị bỏ đi.',
      );
    }

    // Two `yyyy-MM-dd` strings compared as text: that format sorts by day, so no
    // `DateTime` parse is needed and no hour can sneak in (Rule 12). String
    // comparison, not money arithmetic.
    if (_date.compareTo(view.debt.date) < 0) {
      warnings.add(
        'Ngày trả ${formatDisplayDate(_date)} trước ngày phát sinh khoản nợ '
        '(${formatDisplayDate(view.debt.date)}) — gần như chắc chắn là nhập '
        'sai. Vẫn ghi được nếu đúng là như vậy.',
      );
    }

    return warnings;
  }

  /// Validate inline → warn once → write → toast and close.
  Future<void> _save(DebtDetailView view, String currencySymbol) async {
    // `BR-02`, REQ-3. Inline at the field through `errorText`, never a toast: a
    // bad amount belongs where the user is looking (docs/widgets.md). The rule
    // is imported, not re-implemented.
    final amountError = validateAmountInput(_amount.text);
    if (amountError != null) {
      setState(() => _amountError = amountError);
      _amountFocus.requestFocus();
      return;
    }

    // `int` đồng straight off the field — no `double` anywhere on this path
    // (`BR-01`, REQ-3.1).
    final amount = parseAmountInput(_amount.text)!;

    final warnings = _warningsFor(view, amount, currencySymbol);
    if (warnings.isNotEmpty) {
      final proceed = await showPaymentWarningDialog(
        context,
        warnings: warnings,
        remainingAfter: DebtCalc.remainingAfter(
          view.debt,
          view.payments,
          amount,
          today: parseStorageDate(_date),
        ),
        direction: view.debt.direction,
      );
      if (!mounted) return;
      // Backing out keeps the amount and the note exactly as typed.
      if (!proceed) return;
    }

    final note = _note.text.trim();
    setState(() => _busy = true);
    try {
      await ref
          .read(paymentsProvider.notifier)
          .add(
            debtId: view.debt.id,
            amount: amount,
            date: _date,
            note: note.isEmpty ? null : note,
          );
      if (!mounted) return;
      AppToast.success(context, 'Đã ghi lần trả');
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      // `add` is imperative, so this never lands in `AsyncValue.error` by itself
      // (Rule 9). The sheet stays open with everything the user typed — and this
      // is `EC-06`'s second layer: if the debt was deleted while the sheet was
      // open, the `payments.debt_id` foreign key refuses the insert, so no
      // orphan row is created (`AC-PAY-01-12`, REQ-14).
      setState(() => _busy = false);
      AppToast.error(context, 'Không ghi được lần trả: $error');
    }
  }

  /// Confirm → delete → toast. The sheet stays open on both outcomes.
  ///
  /// The preview is built by filtering [target] out of the list and calling the
  /// existing `DebtCalc` functions. That is **list filtering, not money
  /// arithmetic**, which is why it belongs here and why no
  /// `remainingAfterDelete` helper was added to `debt_calc.dart`.
  Future<void> _deletePayment(
    DebtDetailView view,
    Payment target,
    DateTime today,
  ) async {
    final without = view.payments.where((p) => p.id != target.id);

    final confirmed = await showDeletePaymentDialog(
      context,
      payment: target,
      direction: view.debt.direction,
      remainingAfter: DebtCalc.remaining(view.debt, without, today: today),
      // Settled → owing (REQ-12.1). Compared against the *current* status, so a
      // debt that was already owing raises nothing.
      backToOwing:
          view.figures.status == DebtStatus.settled &&
          DebtCalc.status(view.debt, without, today: today) !=
              DebtStatus.settled,
      // And therefore back into the overdue list (`EC-07`). `isOverdue` is false
      // for a settled debt, so this can only be true together with the line
      // above.
      backToOverdue: DebtCalc.isOverdue(view.debt, without, today),
    );
    if (!mounted) return;
    if (!confirmed) return;

    setState(() => _busy = true);
    try {
      await ref.read(paymentsProvider.notifier).delete(target.id);
      if (!mounted) return;
      // No pop: the balance just changed and the user is often fixing more than
      // one row, so the recomputed header is what they need to see next.
      setState(() => _busy = false);
      AppToast.success(context, 'Đã xoá lần trả');
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppToast.error(context, 'Không xoá được lần trả: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watched, not read. This is the sheet's only source of the debt, and a
    // `ref.read` of a provider nothing watches sits on `AsyncLoading` forever —
    // the sheet would render nothing at all, silently.
    final detail = ref.watch(debtDetailProvider(widget.debtId));
    // Watched too: `DebtCalc.isOverdue` needs today, and reading the clock in a
    // callback would answer for the day the app was opened.
    final today = ref.watch(currentDateProvider);
    // Watched so a currency change actually reaches the warning sentences.
    // `ref.read` here would find `settingsProvider` unsubscribed and silently
    // fall back to `đ`.
    final symbol = ref.watch(currencySymbolProvider);

    return _shell(
      detail.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => AppEmptyState(
          icon: AppIcons.error,
          title: 'Không đọc được khoản nợ này',
          message: '$error',
          actionLabel: 'Đóng',
          onAction: () => Navigator.of(context).pop(),
        ),
        data: (view) {
          // `AsyncData(null)` — and only that — means the debt is gone. Loading
          // and error must never be read as a deletion (`EC-06`).
          if (view == null) return _gone(context);
          _prime(view.figures, today);
          return _form(context, view, today, symbol);
        },
      ),
    );
  }

  Widget _shell(Widget body) {
    return Padding(
      // Lifts the sheet above the keyboard so the note field stays reachable.
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(child: body),
    );
  }

  /// The debt vanished while the sheet was open (`EC-06`, `AC-PAY-01-12`).
  ///
  /// Its own wording, and **no form and no save button** — that is the block:
  /// there is nothing to attach a payment to, so the only action offered is
  /// closing. "Chưa ghi lần trả nào" must never appear here; this is data that
  /// is gone, not data not yet entered (REQ-11.1).
  Widget _gone(BuildContext context) {
    return AppEmptyState(
      icon: AppIcons.debt,
      title: 'Khoản nợ này không còn trong sổ',
      message:
          'Khoản nợ đã bị xoá ở nơi khác, nên không ghi được lần trả cho nó. '
          'Không có gì được lưu lại.',
      actionLabel: 'Đóng',
      onAction: () => Navigator.of(context).pop(),
    );
  }

  Widget _form(
    BuildContext context,
    DebtDetailView view,
    DateTime today,
    String symbol,
  ) {
    final figures = view.figures;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ghi lần trả · ${view.contact.name}',
          style: context.text.titleMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        DebtBalanceHeader(
          principal: view.debt.principal,
          paid: figures.paid,
          remaining: figures.remaining,
          // The overshoot already on the books, for `AF-02`'s sentence. From
          // `DebtCalc`, never written as `-figures.remaining` in a `build()`.
          overpaidBy: DebtCalc.overpayBy(
            view.debt,
            view.payments,
            0,
            today: today,
          ),
          direction: view.debt.direction,
          status: figures.status,
        ),
        // Gốc and lãi as two lines for a debt with interest (`BR-57`); nothing for
        // one without. The amount field below opens on the *rounded* amount owed.
        if (view.debt.interest != null) ...[
          const SizedBox(height: AppSpacing.md),
          InterestBreakdown(
            debt: view.debt,
            balance: DebtCalc.interestOf(view.debt, view.payments, today),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AmountField(
          controller: _amount,
          focusNode: _amountFocus,
          errorText: _amountError,
          // Revalidated per keystroke: an empty field or a `0` must be refused
          // while the user is still looking at it, not on save (REQ-3).
          onChanged: (value) =>
              setState(() => _amountError = validateAmountInput(value)),
        ),
        const SizedBox(height: AppSpacing.lg),
        DateField(
          label: 'Ngày trả *',
          value: _date,
          firstDate: DateTime(2000),
          // Future dates are selectable on purpose (`EC-05`): a transfer already
          // sent counts immediately, and there is no "đã hẹn" state.
          lastDate: DateTime(today.year + 10, today.month, today.day),
          initialPickerDate: _date,
          onChanged: (value) => setState(() => _date = value!),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: _note,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Ghi chú'),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: const Text('Huỷ'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                // Never disabled while idle: a greyed-out button cannot say
                // which field is wrong, and the inline error only appears if the
                // tap lands.
                onPressed: _busy ? null : () => _save(view, symbol),
                child: const Text('Lưu lần trả'),
              ),
            ),
          ],
        ),
        const Divider(height: AppSpacing.xxl),
        PaymentHistoryList(
          payments: view.payments,
          onDelete: _busy
              ? (_) {}
              : (payment) => _deletePayment(view, payment, today),
        ),
      ],
    );
  }
}
