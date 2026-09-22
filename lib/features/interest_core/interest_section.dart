import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_card.dart';
import '../../data/models/interest_terms.dart';
import '../../providers/app_providers.dart';
import '../../utils/date_format.dart';
import '../../utils/debt_calc.dart';
import '../../utils/number_format.dart';
import 'interest_advanced_screen.dart';
import 'interest_draft.dart';
import 'interest_widgets.dart';

/// The **Lãi suất** card of the debt form (`BF-DEBT-04`, mock ①②④).
///
/// A rate field that opens at **0** and does nothing else until the user types
/// something above zero (`REQ-1.1`) — the ordinary no-interest debt is as quick to
/// enter as it ever was. Once a rate is typed, the rest of the *basic* tier
/// appears in place: term, method, a preview.
///
/// Controlled: the parent owns the [InterestDraft] and gets every change through
/// [onChanged]; this widget owns only the text controllers, because a controller
/// rebuilt from state on every keystroke loses the cursor.
///
/// **Advanced options** — lãi kép, lãi quá hạn riêng, mốc bắt đầu tính — live on
/// a screen of their own behind one button, shown only once there is a rate to be
/// advanced about (`BR-77`). What is switched on stays visible here as chips, so
/// closing that screen never hides it (`REQ-6`). Phí and lịch trả are later
/// slices and go on that same screen.
class InterestSection extends ConsumerStatefulWidget {
  const InterestSection({
    super.key,
    required this.draft,
    required this.onChanged,
    required this.principal,
    required this.date,
    required this.dueDate,
    this.locked = false,
    this.lockedReason,
    this.showErrors = false,
  });

  final InterestDraft draft;
  final ValueChanged<InterestDraft> onChanged;

  /// Whole đồng typed in the amount field, or `null` — the preview needs it and
  /// says so when it is missing.
  final int? principal;

  /// `yyyy-MM-dd`, the day the debt arose — where interest starts (`BR-59`).
  final String date;

  /// The due date **as it stands on the form**, filled from the term or typed by
  /// hand (`REQ-2.3`, `REQ-2.4`).
  final String? dueDate;

  /// Read-only: the debt already has a payment, so the rate, unit and method can
  /// no longer change (`REQ-3.1`, `BR-59`) — changing them would rewrite what
  /// every earlier payment was applied to.
  final bool locked;

  /// The sentence explaining why it is [locked]. Required in spirit: a control
  /// that is disabled without saying why is a bug report waiting to be filed.
  final String? lockedReason;

  /// Set by the parent after a failed save, so a missing term shows in the error
  /// colour instead of the quiet hint it shows before the user has tried
  /// anything — the same "say what is missing" rule as the other fields.
  final bool showErrors;

  /// Suggested terms, in months (`BR-63`).
  static const List<int> presetTerms = [6, 12, 24, 36, 60];

  @override
  ConsumerState<InterestSection> createState() => _InterestSectionState();
}

class _InterestSectionState extends ConsumerState<InterestSection> {
  late final TextEditingController _rate;
  late final TextEditingController _term;

  /// The "Khác…" chip is chosen: the term comes from the text field, not a chip.
  late bool _customTerm;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    _rate = TextEditingController(text: draft.rateText);
    final months = draft.termMonths;
    _customTerm =
        months != null && !InterestSection.presetTerms.contains(months);
    _term = TextEditingController(text: _customTerm ? '$months' : '');
  }

  @override
  void dispose() {
    _rate.dispose();
    _term.dispose();
    super.dispose();
  }

  InterestDraft get _draft => widget.draft;

  void _emit(InterestDraft next) => widget.onChanged(next);

  void _pickPreset(int months) {
    setState(() => _customTerm = false);
    _emit(_draft.copyWith(termMonths: months));
  }

  /// Opens the advanced screen and takes back only what it can change. It is
  /// merged into the draft as it stands *now* rather than replacing it, so nothing
  /// the basic card owns (rate, term, method) can be overwritten by a stale copy.
  Future<void> _openAdvanced() async {
    // Otherwise the rate field, still focused underneath, pulls the keyboard back
    // up the moment the advanced screen closes.
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await InterestAdvancedScreen.open(
      context,
      draft: _draft,
      dueDate: widget.dueDate,
    );
    if (!mounted) return;
    _emit(
      _draft.copyWith(
        compound: result.compound,
        compoundAgreed: result.compoundAgreed,
        startsFrom: result.startsFrom,
        overdueRateText: result.overdueRateText,
        overdueUnit: result.overdueUnit,
      ),
    );
  }

  void _pickCustom() {
    setState(() => _customTerm = true);
    final typed = int.tryParse(_term.text);
    _emit(
      typed == null
          ? _draft.copyWith(clearTerm: true)
          : _draft.copyWith(termMonths: typed),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.locked) return _buildLocked(context);

    final draft = _draft;
    final scheme = context.scheme;
    final colors = context.colors;
    final showTermError =
        draft.termMissing &&
        (widget.showErrors || _customTerm || draft.termMonths != null);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lãi suất',
            style: context.text.labelLarge?.copyWith(
              color: colors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _rate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [InterestRateInputFormatter()],
                  onChanged: (text) => _emit(_draft.copyWith(rateText: text)),
                  decoration: const InputDecoration(
                    hintText: '0',
                    suffixText: '%',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 150,
                child: SegmentedButton<InterestRateUnit>(
                  showSelectedIcon: false,
                  selected: {draft.unit},
                  onSelectionChanged: (s) =>
                      _emit(_draft.copyWith(unit: s.first)),
                  segments: const [
                    ButtonSegment(
                      value: InterestRateUnit.month,
                      label: Text('Tháng'),
                    ),
                    ButtonSegment(
                      value: InterestRateUnit.year,
                      label: Text('Năm'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!draft.isOn)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                'Để 0% nếu không tính lãi.',
                style: context.text.bodyMedium?.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ),
          if (draft.rateInvalid)
            InterestErrorLine(
              text:
                  'Lãi suất tối đa ${InterestDraft.maxRateDecimals} số thập phân.',
            ),
          if (draft.isOn) ...[
            if (DebtCalc.exceedsCivilRateCap(draft.ratePpm!, draft.unit))
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: InterestCapWarning(
                  entered: draft.rateText,
                  ratePpm: draft.ratePpm!,
                  unit: draft.unit,
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Kỳ hạn (tháng)',
              style: context.text.labelLarge?.copyWith(
                color: showTermError ? scheme.error : colors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final months in InterestSection.presetTerms)
                  ChoiceChip(
                    label: Text('$months'),
                    selected: !_customTerm && draft.termMonths == months,
                    onSelected: (_) => _pickPreset(months),
                  ),
                ChoiceChip(
                  label: const Text('Khác…'),
                  selected: _customTerm,
                  onSelected: (_) => _pickCustom(),
                ),
              ],
            ),
            if (_customTerm) ...[
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _term,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                onChanged: (text) {
                  final months = int.tryParse(text);
                  _emit(
                    months == null
                        ? _draft.copyWith(clearTerm: true)
                        : _draft.copyWith(termMonths: months),
                  );
                },
                decoration: const InputDecoration(
                  labelText: 'Số tháng',
                  suffixText: 'tháng',
                ),
              ),
            ],
            if (showTermError || (draft.termMonths == null))
              InterestErrorLine(
                text:
                    draft.termError ??
                    'Ghi hoặc chọn kỳ hạn từ 1 đến ${InterestDraft.maxTermMonths} tháng',
                quiet: !showTermError,
              ),
            if (!draft.termMissing)
              _TermEndLine(
                draft: draft,
                date: widget.date,
                dueDate: widget.dueDate,
              ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Cách tính',
              style: context.text.labelLarge?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<InterestMethod>(
                showSelectedIcon: false,
                selected: {draft.method},
                onSelectionChanged: (s) =>
                    _emit(_draft.copyWith(method: s.first)),
                segments: [
                  const ButtonSegment(
                    value: InterestMethod.declining,
                    label: Text(
                      'Giảm dần\ntheo nợ hiện tại',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  ButtonSegment(
                    value: InterestMethod.fixed,
                    // Dimmed, not removed, while compound interest is on — with
                    // the reason on the line below (`BR-65`, `REQ-5.3`).
                    enabled: !draft.compound,
                    label: const Text(
                      'Cố định\ntrên nợ ban đầu',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                draft.compound
                    ? 'Lãi kép đang bật nên chỉ dùng cách "giảm dần". Tắt lãi '
                          'kép ở Tuỳ chọn nâng cao nếu muốn chọn "cố định".'
                    : draft.method == InterestMethod.declining
                    ? 'Trả bớt gốc thì lãi các tháng sau giảm theo.'
                    : 'Lãi luôn tính trên số gốc ban đầu, không giảm khi trả bớt gốc.',
                style: context.text.bodyMedium?.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ),
            if (!draft.termMissing) ...[
              const SizedBox(height: AppSpacing.lg),
              _Preview(
                draft: draft,
                principal: widget.principal,
                date: widget.date,
                dueDate: widget.dueDate,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _AdvancedEntry(
              draft: draft,
              dueDate: widget.dueDate,
              showErrors: widget.showErrors,
              onOpen: _openAdvanced,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocked(BuildContext context) {
    final draft = _draft;
    final colors = context.colors;
    final terms = draft.toTerms();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Lãi suất',
                style: context.text.labelLarge?.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(AppIcons.locked, size: 16, color: colors.onSurfaceMuted),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            terms == null ? 'Không có lãi' : describeInterestTerms(terms),
            style: context.text.bodyLarge,
          ),
          if (widget.lockedReason != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                widget.lockedReason!,
                style: context.text.bodyMedium?.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// `2,78%/tháng · 12 tháng · giảm dần` — the terms in the unit the user entered
/// (`BR-64`), for a read-only line.
String describeInterestTerms(InterestTerms terms) {
  final unit = terms.rateUnit == InterestRateUnit.month ? 'tháng' : 'năm';
  final method = terms.method == InterestMethod.declining
      ? 'giảm dần theo nợ hiện tại'
      : 'cố định trên nợ ban đầu';
  final overdue = terms.overdueRatePpm;
  final overdueUnit = terms.overdueRateUnit == InterestRateUnit.month
      ? 'tháng'
      : 'năm';
  return [
    '${formatRatePpm(terms.ratePpm)}%/$unit',
    '${terms.termMonths} tháng',
    method,
    if (terms.compound) 'lãi kép',
    if (overdue != null) 'quá hạn ${formatRatePpm(overdue)}%/$overdueUnit',
    if (terms.startsFrom == InterestStart.dueDate) 'tính từ hạn trả',
  ].join(' · ');
}

/// *"Đáo hạn 21/09/2027 — điền vào Hạn trả"*, or — when the user has typed a due
/// date by hand — *"Hạn trả ≈ 9 tháng kể từ ngày phát sinh"* (`REQ-2.3`,
/// `REQ-2.4`). The two must never contradict each other on screen.
class _TermEndLine extends StatelessWidget {
  const _TermEndLine({
    required this.draft,
    required this.date,
    required this.dueDate,
  });

  final InterestDraft draft;
  final String date;
  final String? dueDate;

  @override
  Widget build(BuildContext context) {
    final months = draft.termMonths!;
    final end = DebtCalc.termEnd(date, months);
    final typedByHand = dueDate != null && dueDate != end;

    final text = typedByHand
        ? 'Hạn trả ${formatDisplayDate(dueDate!)} ≈ '
              '${DebtCalc.approxMonths(date, dueDate!)} tháng kể từ ngày phát sinh.'
        : 'Đáo hạn ${formatDisplayDate(end)} — điền vào Hạn trả.';

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        text,
        style: context.text.bodyMedium?.copyWith(
          color: context.colors.onSurfaceMuted,
        ),
      ),
    );
  }
}

/// What the terms come to, before the debt is saved (`BF-DEBT-04` `AC-17`).
///
/// **Projected** — no payments exist yet, so this is what the term would cost if
/// nothing were paid early. Every figure comes from `DebtCalc`; nothing is
/// computed here (rule 2). Interest shows exact to 4 decimals unless the user
/// presses **Làm tròn** (`BR-62`), which rounds the *shown* number once and
/// changes nothing else.
class _Preview extends ConsumerWidget {
  const _Preview({
    required this.draft,
    required this.principal,
    required this.date,
    required this.dueDate,
  });

  final InterestDraft draft;
  final int? principal;
  final String date;
  final String? dueDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    // The compound agreement gates *saving*, not *calculating*: a preview that
    // vanished (and blamed the missing amount) until the box was ticked would show
    // the user nothing at the very moment they are deciding whether to tick it.
    final terms = draft.copyWith(compoundAgreed: true).toTerms();
    final amount = principal;

    Widget box(List<Widget> children) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );

    if (terms == null || amount == null || amount <= 0) {
      return box([
        Text(
          'Nhập số tiền để xem lãi dự kiến.',
          style: context.text.bodyMedium?.copyWith(
            color: colors.onSurfaceMuted,
          ),
        ),
      ]);
    }
    if (amount > Van.maxDong) {
      return box([
        Text(
          'Khoản có lãi tối đa ${formatMoney(Van.maxDong)}.',
          style: context.text.bodyMedium?.copyWith(color: context.scheme.error),
        ),
      ]);
    }

    final rounded = ref.watch(interestRoundedProvider);
    final symbol = ref.watch(currencySymbolProvider);

    final end = dueDate ?? DebtCalc.termEnd(date, terms.termMonths);

    String show(Van value) => rounded
        ? formatMoney(value.roundedDong, currencySymbol: symbol)
        : formatVan(value, currencySymbol: symbol);

    // Every figure is asked of `DebtCalc.projectedInterest` — the very replay the
    // saved debt will use — so the preview and the balance cannot part company,
    // even for compound interest, an overdue rate or interest from the due date
    // (`REQ-7`, rule 2). Nothing is computed here.
    Van project(String to) => DebtCalc.projectedInterest(
      principal: amount,
      terms: terms,
      date: date,
      dueDate: dueDate,
      to: to,
    );

    const gap = SizedBox(height: AppSpacing.xs);
    final List<Widget> lines;
    try {
      if (terms.startsFrom == InterestStart.dueDate) {
        final due = dueDate;
        if (due == null) {
          return box([
            Text(
              'Cần có Hạn trả để xem lãi.',
              style: context.text.bodyMedium?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ]);
        }
        // From the due date there is nothing to project *before* it (`BR-59`):
        // say so, and show what the first month after it costs instead.
        lines = [
          Text(
            'Chưa có lãi trước hạn trả.',
            style: context.text.bodyMedium?.copyWith(
              color: colors.onSurfaceMuted,
            ),
          ),
          gap,
          _Line(
            label: 'Lãi một tháng sau hạn',
            value: show(project(DebtCalc.termEnd(due, 1))),
          ),
        ];
      } else {
        final oneMonth = project(DebtCalc.termEnd(date, 1));
        final whole = project(end);
        final total = Van.fromDong(amount) + whole;
        lines = [
          _Line(label: 'Lãi một tháng', value: show(oneMonth)),
          gap,
          _Line(label: 'Lãi dự kiến cả kỳ', value: show(whole)),
          gap,
          if (terms.overdueRatePpm != null) ...[
            if (dueDate == null)
              // With no due date there is no "after it": the overdue rate
              // would never apply, and showing the in-term rate as if it were
              // the overdue one would be a wrong number (`BR-66`).
              Text(
                'Chưa có Hạn trả nên lãi quá hạn chưa áp dụng.',
                style: context.text.bodyMedium?.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              )
            else
              // The term ends on the due date, so the whole-term figure is all
              // in-term interest; the overdue rate shows in the month after it.
              _Line(
                label: 'Lãi một tháng sau hạn (lãi quá hạn)',
                value: show(project(DebtCalc.termEnd(end, 1)) - whole),
              ),
            gap,
          ],
          _Line(
            label: 'Tổng phải trả dự kiến',
            value: show(total),
            strong: true,
          ),
        ];
      }
    } on StateError {
      return box([
        Text(
          'Lãi vượt giới hạn tính toán — kiểm tra lại số tiền và lãi suất.',
          style: context.text.bodyMedium?.copyWith(color: context.scheme.error),
        ),
      ]);
    }

    return box([
      ...lines,
      const SizedBox(height: AppSpacing.sm),
      Row(
        children: [
          Expanded(
            child: Text(
              rounded ? 'Đã làm tròn về đồng.' : 'Lãi giữ 4 số thập phân.',
              style: context.text.bodyMedium?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ),
          FilterChip(
            label: const Text('Làm tròn'),
            selected: rounded,
            onSelected: (value) =>
                ref.read(interestRoundedProvider.notifier).state = value,
          ),
        ],
      ),
    ]);
  }
}

/// The one button that opens the advanced screen, with the count of what is on
/// and a chip for each — so closing the screen never hides a thing the user
/// switched on (`REQ-6`, `AC-DEBT-04-42`). Also where the advanced problems
/// surface once the screen is closed: an overdue rate over the cap, and whatever
/// stops the debt from being saved (`AC-DEBT-04-56`, `-57`).
class _AdvancedEntry extends StatelessWidget {
  const _AdvancedEntry({
    required this.draft,
    required this.dueDate,
    required this.showErrors,
    required this.onOpen,
  });

  final InterestDraft draft;
  final String? dueDate;
  final bool showErrors;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final count = draft.advancedCount;
    final chips = draft.summaryChips();
    final error = draft.advancedError(dueDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton(
          key: const ValueKey('interest-advanced-button'),
          onPressed: onOpen,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSpacing.controlH),
          ),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    // Flexible: a big system font or a narrow phone shrinks the
                    // title with an ellipsis instead of overflowing the button —
                    // and only then; it takes the room it needs, not half of it.
                    const Flexible(
                      child: Text(
                        'Tuỳ chọn nâng cao',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        key: const ValueKey('interest-advanced-count'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          '$count',
                          style: context.text.labelLarge?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(AppIcons.chevronRight, size: 18),
            ],
          ),
        ),
        if (count == 0)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              'Lãi kép · lãi quá hạn · mốc bắt đầu tính. Đa số khoản không cần.',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceMuted,
              ),
            ),
          ),
        if (chips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final chip in chips)
                  ActionChip(label: Text(chip), onPressed: onOpen),
              ],
            ),
          ),
        if (draft.overdueExceedsCap)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: InterestCapWarning(
              entered: draft.overdueRateText,
              ratePpm: draft.overdueRatePpm!,
              unit: draft.overdueUnit,
              subject: 'Lãi quá hạn',
            ),
          ),
        if (error != null) InterestErrorLine(text: error, quiet: !showErrors),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = (strong ? context.text.titleMedium : context.text.labelLarge)
        ?.copyWith(
          // Tabular figures: a column of amounts must not jitter (docs/tokens.md).
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            label,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceMuted,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        // Scaled down rather than cut: shortening an amount is losing digits.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(value, style: style, maxLines: 1),
          ),
        ),
      ],
    );
  }
}
