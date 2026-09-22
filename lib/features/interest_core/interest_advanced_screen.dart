import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_card.dart';
import '../../data/models/interest_terms.dart';
import '../../utils/date_format.dart';
import 'interest_draft.dart';
import 'interest_widgets.dart';

/// The **advanced** tier of interest, on a screen of its own (`BF-DEBT-04`
/// `BR-77`, mock ③).
///
/// Behind one button so that the person who just wants "2%/tháng, 12 tháng" never
/// scrolls past it. This slice has one group, *Lãi nâng cao* — lãi kép, lãi quá
/// hạn suất riêng, mốc bắt đầu tính. The fee and schedule groups of later slices
/// go on this same screen.
///
/// **Returns the draft** it was given, edited, through `Navigator.pop` — from
/// *Xong* **and** from the back button. There is no silent "cancel" that throws
/// away what was switched on (`REQ-6`): a thing the user turned on must not
/// vanish because they left the screen the wrong way.
///
/// It holds no business rule of its own. What may be combined, what is required
/// and what the warnings say all live on [InterestDraft] and [DebtCalc]; this
/// screen only shows them, and shows an option that cannot be chosen **dimmed with
/// its reason** rather than hiding it (`REQ-5.3`).
class InterestAdvancedScreen extends StatefulWidget {
  const InterestAdvancedScreen({
    super.key,
    required this.draft,
    required this.dueDate,
  });

  final InterestDraft draft;

  /// The form's **Hạn trả**, `yyyy-MM-dd`, or `null` — interest from the due date
  /// has nothing to count from without it (`AC-DEBT-04-57`).
  final String? dueDate;

  /// Opens the screen and returns the edited draft — [draft] itself if the route
  /// was dismissed some way that carried no result.
  static Future<InterestDraft> open(
    BuildContext context, {
    required InterestDraft draft,
    required String? dueDate,
  }) async {
    final result = await Navigator.of(context).push<InterestDraft>(
      MaterialPageRoute(
        builder: (_) => InterestAdvancedScreen(draft: draft, dueDate: dueDate),
      ),
    );
    return result ?? draft;
  }

  @override
  State<InterestAdvancedScreen> createState() => _InterestAdvancedScreenState();
}

class _InterestAdvancedScreenState extends State<InterestAdvancedScreen> {
  late InterestDraft _draft = widget.draft;
  late final TextEditingController _overdue = TextEditingController(
    text: widget.draft.overdueRateText,
  );

  @override
  void dispose() {
    _overdue.dispose();
    super.dispose();
  }

  /// Applies [change] to the draft **as it is now**, not as it was when the widget
  /// last built: a callback that captured the built draft would overwrite an edit
  /// made a moment earlier that had not been rebuilt yet.
  void _update(InterestDraft Function(InterestDraft draft) change) =>
      setState(() => _draft = change(_draft));

  void _pickStart(InterestStart start) {
    // The draft drops a typed overdue rate when interest starts from the due date
    // (`AC-DEBT-04-55`); the field has to follow, or it would show a number the
    // debt no longer has.
    final next = _draft.copyWith(startsFrom: start);
    if (next.overdueRateText != _overdue.text) _overdue.text = '';
    _update((draft) => draft.copyWith(startsFrom: start));
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final colors = context.colors;
    final muted = context.text.bodyMedium?.copyWith(
      color: colors.onSurfaceMuted,
    );

    // A compound draft that is somehow already fixed stays switchable *off*:
    // dimming the only way out of a bad state would be a trap.
    final compoundBlocked =
        draft.method == InterestMethod.fixed && !draft.compound;
    final fromDue = draft.startsFrom == InterestStart.dueDate;
    final dueDate = widget.dueDate;

    return PopScope<InterestDraft>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_draft);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Tuỳ chọn nâng cao')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lãi nâng cao', style: context.text.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Lãi kép · lãi quá hạn · mốc tính', style: muted),
                    const SizedBox(height: AppSpacing.md),

                    // ---- lãi kép ------------------------------------------
                    SwitchListTile(
                      key: const ValueKey('advanced-compound'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Lãi kép'),
                      subtitle: Text(
                        compoundBlocked
                            ? 'Chỉ dùng với cách tính "giảm dần". Đổi cách '
                                  'tính ở màn trước để bật lãi kép.'
                            : 'Nhập lãi vào gốc mỗi tháng tròn.',
                      ),
                      value: draft.compound,
                      onChanged: compoundBlocked
                          ? null
                          : (value) =>
                                _update((d) => d.copyWith(compound: value)),
                    ),
                    if (draft.compound) ...[
                      CheckboxListTile(
                        key: const ValueKey('advanced-compound-agreed'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text(
                          'Hai bên đã thoả thuận nhập lãi vào gốc',
                        ),
                        subtitle: const Text('Bắt buộc mới lưu được lãi kép.'),
                        value: draft.compoundAgreed,
                        onChanged: (value) => _update(
                          (d) => d.copyWith(compoundAgreed: value ?? false),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const InterestWarningBox(
                        text:
                            'Lãi tính trên lãi có thể không đòi được theo '
                            'luật. Chỉ bật khi hai bên thật sự đã thoả thuận. '
                            'App không tư vấn pháp luật.',
                      ),
                    ],

                    // ---- lãi quá hạn --------------------------------------
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Lãi suất quá hạn',
                      style: context.text.labelLarge?.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (fromDue)
                      Text(
                        'Đang tính lãi từ hạn trả, nên lãi suất bạn đã nhập '
                        'chính là lãi quá hạn. Không có lãi suất quá hạn riêng.',
                        style: muted,
                      )
                    else ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('advanced-overdue-rate'),
                              controller: _overdue,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [InterestRateInputFormatter()],
                              onChanged: (text) => _update(
                                (d) => d.copyWith(overdueRateText: text),
                              ),
                              decoration: const InputDecoration(
                                hintText: '—',
                                suffixText: '%',
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          SizedBox(
                            width: 150,
                            child: SegmentedButton<InterestRateUnit>(
                              key: const ValueKey('advanced-overdue-unit'),
                              showSelectedIcon: false,
                              selected: {draft.overdueUnit},
                              onSelectionChanged: (s) => _update(
                                (d) => d.copyWith(overdueUnit: s.first),
                              ),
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
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          'Áp dụng từ ngày sau hạn trả. Để trống thì lãi vẫn '
                          'theo lãi suất trong hạn.',
                          style: muted,
                        ),
                      ),
                      if (draft.overdueInvalid)
                        InterestErrorLine(
                          text:
                              'Lãi quá hạn tối đa '
                              '${InterestDraft.maxRateDecimals} số thập phân.',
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
                    ],

                    // ---- mốc bắt đầu tính ---------------------------------
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Bắt đầu tính lãi',
                      style: context.text.labelLarge?.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<InterestStart>(
                        key: const ValueKey('advanced-starts-from'),
                        showSelectedIcon: false,
                        selected: {draft.startsFrom},
                        onSelectionChanged: (s) => _pickStart(s.first),
                        segments: const [
                          ButtonSegment(
                            value: InterestStart.date,
                            label: Text('Từ ngày\nphát sinh'),
                          ),
                          ButtonSegment(
                            value: InterestStart.dueDate,
                            label: Text('Từ hạn trả'),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(
                        fromDue
                            ? 'Không có lãi cho tới hết ngày hạn trả; từ ngày '
                                  'sau đó lãi chạy. Trả trước hạn chỉ trừ vào '
                                  'gốc.'
                            : 'Lãi chạy từ ngày phát sinh khoản.',
                        style: muted,
                      ),
                    ),
                    if (fromDue && dueDate == null)
                      const InterestErrorLine(
                        text: InterestDraft.dueDateRequired,
                      )
                    else if (fromDue && dueDate != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          'Hạn trả ${formatDisplayDate(dueDate)}.',
                          style: muted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                key: const ValueKey('advanced-done'),
                onPressed: () => Navigator.of(context).pop(_draft),
                child: const Text('Xong'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
