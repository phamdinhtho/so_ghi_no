import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_toast.dart';
import '../../core/widgets/contact_avatar.dart';
import '../../core/widgets/money_text.dart';
import '../../data/models/contact.dart';
import '../../data/models/debt_direction.dart';
import '../../providers/app_providers.dart';
import '../../utils/date_format.dart';
import '../../utils/debt_calc.dart';
import '../../utils/number_format.dart';
import '../interest_core/interest_draft.dart';
import '../interest_core/interest_section.dart';
import 'debt_entry_validation.dart';
import 'widgets/amount_field.dart';
import 'widgets/contact_picker_sheet.dart';
import 'widgets/date_field.dart';
import 'widgets/direction_picker.dart';
import '../../core/theme/app_icons.dart';

/// Ghi khoản nợ — the form that writes one row into `debts`.
///
/// A full screen, not a bottom sheet: six fields, a date picker and a nested
/// contact sheet. In a sheet the keyboard comes up over the field being typed
/// into.
///
/// Field order is fixed and **starts with the direction** (`BF-DEBT-01` Main
/// Flow 2-7). Everything else on the form is meaningless until the app knows
/// which way the money went.
///
/// The draft lives in this `State`, not in a provider: nothing else reads it,
/// and a notifier would outlive the screen — so the next time the form opened it
/// would still hold the abandoned draft, which is exactly what `EC-06` forbids.
/// Everything a re-entry can carry over — **except the direction**.
///
/// The omission is the point. `BF-DEBT-02` `AF-02` sends the user here after
/// deleting a debt whose direction was wrong, and that is the only way to fix
/// one (`BR-10`). Carrying the direction over would hand back exactly the value
/// they came here to change, and pre-selecting it would also defeat `AC-01-03`.
typedef DebtDraft = ({
  int? contactId,
  int? principal,
  String? date,
  String? dueDate,
  String? note,
});

class DebtEntryScreen extends ConsumerStatefulWidget {
  const DebtEntryScreen({super.key, this.initial});

  /// Pre-fills the form. Used by `AF-02` so re-entering a debt after fixing its
  /// direction isn't a full retype.
  final DebtDraft? initial;

  @override
  ConsumerState<DebtEntryScreen> createState() => _DebtEntryScreenState();
}

class _DebtEntryScreenState extends ConsumerState<DebtEntryScreen> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final FocusNode _amountFocus = FocusNode();

  // Scroll targets, so a save attempt can bring the first failing field into
  // view instead of reporting an error the user cannot see.
  final GlobalKey _directionKey = GlobalKey();
  final GlobalKey _contactKey = GlobalKey();
  final GlobalKey _amountKey = GlobalKey();
  final GlobalKey _interestKey = GlobalKey();

  /// `null` = chưa chọn. The state the form opens in, and the whole reason
  /// `DirectionPicker` allows an empty selection (REQ-1).
  DebtDirection? _direction;
  Contact? _contact;

  /// `yyyy-MM-dd`. Pre-filled with today (REQ-7) and never clearable
  /// (`BR-12`).
  late String _date;

  /// `yyyy-MM-dd` or `null` — "không có hạn" is a valid, common answer, and the
  /// form never invents one (`BR-11`, REQ-8).
  String? _dueDate;

  /// The interest half of the form (`BF-DEBT-04`). Rate 0 — the default — means
  /// no interest and nothing else here matters (`REQ-1.1`).
  InterestDraft _interest = const InterestDraft();

  /// [_dueDate] was filled in by the term rather than typed. Only that kind may
  /// be taken back when interest is switched off — a deadline the user chose is
  /// theirs (`BR-11`, [syncDueDate]).
  bool _dueFromTerm = false;

  /// Set after a failed save so a missing term shows as an error.
  bool _interestShowErrors = false;

  String? _directionError;
  String? _contactError;
  String? _amountError;

  bool _saving = false;

  /// Set the instant the write succeeds, so the pop that follows isn't mistaken
  /// for abandoning a filled-in form.
  bool _saved = false;

  /// Captured once so the date pickers' bounds cannot shift mid-session.
  late final DateTime _today = todayDateOnly();

  @override
  void initState() {
    super.initState();
    final draft = widget.initial;
    _date = draft?.date ?? toStorageDate(todayDateOnly());
    _dueDate = draft?.dueDate;
    if (draft?.principal != null) {
      _amount.text = formatAmountInput('${draft!.principal}');
    }
    if (draft?.note != null) _note.text = draft!.note!;
    // `_direction` stays null on purpose — see [DebtDraft].
  }

  /// Resolves the drafted contact id once the contact list is available.
  ///
  /// Done in `build` rather than `initState` because `contactsProvider` may not
  /// have resolved yet when the screen mounts, and reading it early would find
  /// `AsyncLoading` and silently leave the field empty — the same trap that
  /// shipped once in `contact_form_sheet.dart`.
  void _adoptDraftContact(List<Contact> contacts) {
    final wantedId = widget.initial?.contactId;
    if (wantedId == null || _contact != null) return;
    final match = contacts.where((c) => c.id == wantedId).firstOrNull;
    if (match != null) _contact = match;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  bool get _isDirty =>
      isDirty(
        direction: _direction,
        contactId: _contact?.id,
        amountRaw: _amount.text,
        dueDate: _dueDate,
        note: _note.text,
      ) ||
      _interest != const InterestDraft();

  /// Every change to the interest card goes through here so the due date follows
  /// the term (`REQ-2.3`) by one rule, in one place.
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

  String? get _dueDateWarning => dueDateBeforeDebtDate(_date, _dueDate)
      ? 'Hạn trả trước ngày phát sinh — có phải hai ngày bị nhập lẫn?'
      : null;

  Future<void> _pickContact() async {
    final picked = await ContactPickerSheet.show(context);
    if (picked == null || !mounted) return;
    // Only the contact changes. Every other field keeps what the user typed,
    // which is what makes the create-in-place path of `AF-01` worth having.
    setState(() {
      _contact = picked;
      _contactError = null;
    });
  }

  /// Runs every rule and returns whether the form may be saved.
  bool _validate() {
    final direction = validateDirection(_direction);
    final contact = validateContact(_contact?.id);
    var amount = validateAmountInput(_amount.text);
    // Interest works in 0,0001 đồng inside a 64-bit int, so there is a ceiling on
    // the principal — refused here, at the field, not as a crash later.
    if (amount == null && _interest.isOn) {
      final typed = parseAmountInput(_amount.text);
      if (typed != null && typed > Van.maxDong) {
        amount = 'Khoản có lãi tối đa ${formatMoney(Van.maxDong)}';
      }
    }
    // Beyond the rate and term: the advanced options must be savable as they
    // stand — compound confirmed, not combined with fixed, from-due-date with
    // a due date (`REQ-3.1`, `REQ-5.1`, `AC-DEBT-04-57`).
    final interestOk =
        !_interest.rateInvalid &&
        !_interest.termMissing &&
        _interest.advancedError(_dueDate) == null;

    setState(() {
      _directionError = direction;
      _contactError = contact;
      _amountError = amount;
      _interestShowErrors = !interestOk;
    });

    if (direction == null && contact == null && amount == null && interestOk) {
      return true;
    }
    _revealFirstError();
    return false;
  }

  /// Scrolls the topmost failing field into view.
  ///
  /// The save button is deliberately never disabled, so this is the other half
  /// of that decision: pressing save has to *say* what is missing, and an error
  /// message below the fold says nothing (`AC-DEBT-01-03`).
  void _revealFirstError() {
    final target = _directionError != null
        ? _directionKey
        : _contactError != null
        ? _contactKey
        : _amountError != null
        ? _amountKey
        : (_interestShowErrors ? _interestKey : null);
    final targetContext = target?.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 250),
      alignment: 0.1,
    );
  }

  /// Validate → warn about swapped dates → confirm the contact still exists →
  /// write **one** debt → toast and close.
  ///
  /// `add` is called exactly once and nothing else is read or written. The
  /// opposing debt of the same contact is deliberately left alone: netting them
  /// "for tidiness" would erase two real debts into one wrong one (`BR-21`,
  /// `AC-DEBT-01-06`). It is worth saying out loud, because doing nothing looks
  /// like an omission to whoever reads this next.
  Future<void> _submit() async {
    if (!_validate()) return;

    // REQ-9 / `EC-04`: warn, then let the user through. Not a hard block — a
    // real agreement can look like this.
    if (dueDateBeforeDebtDate(_date, _dueDate)) {
      final proceed = await _confirmDueDateBeforeDebtDate();
      if (!mounted) return;
      if (!proceed) return;
    }

    final contact = _contact!;

    // `EC-07`, first of two nets. Awaited rather than read off a possibly
    // unresolved `AsyncValue`: this screen doesn't watch `contactsProvider`, and
    // a bare `.valueOrNull` there would be `null` while loading — which would
    // read as "the contact is gone" and reject a perfectly good save.
    final contacts = await ref.read(contactsProvider.future);
    if (!mounted) return;
    if (!contacts.any((c) => c.id == contact.id)) {
      setState(() {
        // Only the contact slot is cleared. Wiping the form would punish the
        // user for something another screen did (REQ-12).
        _contact = null;
        _contactError = 'Đối tác không còn trong sổ, chọn lại';
      });
      _revealFirstError();
      return;
    }

    // `int` đồng, straight from the field. No `double` anywhere on this path.
    final principal = parseAmountInput(_amount.text)!;
    final note = _note.text.trim();

    setState(() => _saving = true);
    try {
      await ref
          .read(debtsProvider.notifier)
          .add(
            contactId: contact.id,
            direction: _direction!,
            principal: principal,
            date: _date,
            // Passed through as-is: `null` stays `null` (`BR-11`, REQ-8).
            dueDate: _dueDate,
            note: note.isEmpty ? null : note,
            // `null` when the rate is 0: no row is written, and the debt is
            // exactly what it was before interest existed (`BR-52`).
            interest: _interest.toTerms(),
          );
      if (!mounted) return;
      // Set before popping so `PopScope` lets this pop through instead of
      // offering to discard a form that has already been saved.
      _saved = true;
      AppToast.success(context, 'Đã ghi khoản nợ');
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      // `add` is imperative, so this never lands in `AsyncValue.error` on its
      // own (Rule 9). Second net for `EC-07`: the FK fails if the contact
      // disappeared between the check above and here. Either way the form stays
      // open with everything the user typed.
      setState(() => _saving = false);
      AppToast.error(context, 'Không lưu được: $error');
    }
  }

  /// `EC-04` — warns that the two dates look swapped, then lets the user decide.
  Future<bool> _confirmDueDateBeforeDebtDate() async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hạn trả trước ngày phát sinh'),
        // Both dates spelled out: the user cannot judge the warning without
        // seeing which two values triggered it.
        content: Text(
          'Ngày phát sinh ${formatDisplayDate(_date)}, '
          'hạn trả ${formatDisplayDate(_dueDate!)}. '
          'Thường là hai ngày bị nhập lẫn — vẫn lưu được nếu đúng ý bạn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Sửa lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Vẫn lưu'),
          ),
        ],
      ),
    );
    return proceed ?? false;
  }

  /// `EC-06` — asks before throwing away a half-filled form.
  ///
  /// Names the amount and the contact rather than asking "Bạn có chắc không?".
  /// There is no draft saved anywhere and no undo, so the user has to be able to
  /// see what they are about to lose (Rule 10).
  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (_) => _DiscardDraftDialog(
        amount: parseAmountInput(_amount.text),
        direction: _direction,
        contactName: _contact?.name,
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    // Watched, not read: the drafted contact can only be resolved once the list
    // has actually arrived.
    _adoptDraftContact(ref.watch(contactsProvider).valueOrNull ?? const []);

    return PopScope(
      // An untouched form closes with no questions asked. Confirming a discard
      // of nothing teaches the user to dismiss the dialog without reading it,
      // and then it stops protecting the case that matters.
      canPop: _saved || !_isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await _confirmDiscard();
        // `context.mounted`, not `mounted`: this is `build`'s context, and the
        // analyzer (rightly) does not accept the State's flag as a guard for it.
        if (!context.mounted) return;
        if (!discard) return;
        // Nothing is persisted on the way out — the draft only ever existed in
        // this State (`EC-06` postcondition).
        Navigator.of(context).pop();
      },
      child: _buildForm(context),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ghi khoản nợ'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _submit,
            child: const Text('Lưu'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            DirectionPicker(
              key: _directionKey,
              value: _direction,
              errorText: _directionError,
              onChanged: (value) => setState(() {
                _direction = value;
                _directionError = null;
              }),
            ),
            const SizedBox(height: AppSpacing.lg),
            _ContactField(
              key: _contactKey,
              contact: _contact,
              errorText: _contactError,
              onTap: _pickContact,
            ),
            const SizedBox(height: AppSpacing.lg),
            AmountField(
              key: _amountKey,
              controller: _amount,
              focusNode: _amountFocus,
              errorText: _amountError,
              // Revalidated on every keystroke: `0` has to be refused while the
              // user is still looking at the field (`EC-02`, REQ-6).
              onChanged: (value) =>
                  setState(() => _amountError = validateAmountInput(value)),
            ),
            const SizedBox(height: AppSpacing.lg),
            DateField(
              label: 'Ngày phát sinh *',
              value: _date,
              firstDate: DateTime(2000),
              // Provisional, see OQ-2 in requirements.md: the business spec is
              // silent on future debt dates, so this stays at today until it is
              // answered. One line to change either way.
              lastDate: _today,
              initialPickerDate: _date,
              onChanged: (value) => setState(() {
                _date = value!;
                // A term-filled due date follows the new start; a typed one does
                // not (`REQ-2.4`).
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
              emptyLabel: 'Không có hạn',
              clearable: true,
              firstDate: DateTime(2000),
              lastDate: DateTime(_today.year + 10, _today.month, _today.day),
              // Opens next to the debt date rather than today, because that is
              // the day the deadline is being measured from.
              initialPickerDate: _date,
              warningText: _dueDateWarning,
              // Picked or cleared by hand: no longer the term's to take back.
              onChanged: (value) => setState(() {
                _dueDate = value;
                _dueFromTerm = false;
              }),
            ),
            const SizedBox(height: AppSpacing.lg),
            InterestSection(
              key: _interestKey,
              draft: _interest,
              onChanged: _onInterestChanged,
              principal: parseAmountInput(_amount.text),
              date: _date,
              dueDate: _dueDate,
              showErrors: _interestShowErrors,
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
              // Never disabled while idle. A greyed-out button cannot tell the
              // user that the direction is what is missing — it just leaves them
              // guessing, and `AC-DEBT-01-03` asks for the opposite.
              onPressed: _saving ? null : _submit,
              child: const Text('Lưu khoản nợ'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The contact slot — a tappable field, not a dropdown.
///
/// A dropdown of every contact stops being usable at 30 people and has nowhere
/// to put the create-in-place row, which is the whole of `AF-01`.
class _ContactField extends StatelessWidget {
  const _ContactField({
    super.key,
    required this.contact,
    required this.errorText,
    required this.onTap,
  });

  final Contact? contact;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chosen = contact;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Đối tác *',
          errorText: errorText,
          suffixIcon: const Icon(AppIcons.dropdown),
        ),
        child: chosen == null
            ? Text(
                'Chưa chọn đối tác',
                style: context.text.bodyLarge?.copyWith(
                  color: context.colors.onSurfaceMuted,
                ),
              )
            : Row(
                children: [
                  ContactAvatar(
                    name: chosen.name,
                    colorIndex: chosen.colorIndex,
                    size: 28,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      chosen.name,
                      style: context.text.bodyLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Confirms abandoning a half-filled form, stating what will be lost.
class _DiscardDraftDialog extends StatelessWidget {
  const _DiscardDraftDialog({
    required this.amount,
    required this.direction,
    required this.contactName,
  });

  /// Đồng, already parsed — `null` when nothing numeric was typed.
  final int? amount;

  /// `null` when the user hadn't picked a direction yet.
  final DebtDirection? direction;

  final String? contactName;

  @override
  Widget build(BuildContext context) {
    final typedAmount = amount;

    return AlertDialog(
      title: const Text('Bỏ khoản nợ đang ghi?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (typedAmount == null)
            Text(
              contactName == null
                  ? 'Những gì bạn vừa điền sẽ không được lưu.'
                  : 'Đối tác $contactName đang chọn sẽ bị bỏ.',
              style: context.text.bodyLarge,
            )
          else
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Số tiền ', style: context.text.bodyLarge),
                // MoneyText once the direction is known, `formatMoney` before
                // then — never `toString()` on an amount, and never a
                // hand-rolled separator (Rule 1, docs/conventions.md).
                if (direction == null)
                  Text(
                    formatMoney(typedAmount),
                    style: context.text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  MoneyText(amount: typedAmount, direction: direction),
                Text(
                  contactName == null
                      ? ' sẽ không được lưu.'
                      : ' cho $contactName sẽ không được lưu.',
                  style: context.text.bodyLarge,
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Không có bản nháp nào được giữ lại.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceMuted,
            ),
          ),
        ],
      ),
      actions: [
        // Destructive action on the left, safe default on the right: the reflex
        // tap lands on "keep filling", not on losing the form.
        TextButton(
          style: TextButton.styleFrom(foregroundColor: context.scheme.error),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Bỏ'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Tiếp tục điền'),
        ),
      ],
    );
  }
}
