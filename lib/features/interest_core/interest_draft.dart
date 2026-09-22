import '../../data/models/interest_terms.dart';
import '../../utils/debt_calc.dart';

/// The interest half of the debt form, as the user has typed it so far.
///
/// **Pure Dart** — no Flutter, no Riverpod — like `debt_entry_validation.dart`,
/// so every rule about what may be typed and what may be saved is testable
/// without a widget. It holds *text*, not numbers: the rate field has to keep
/// what the person typed (`2,7` on the way to `2,78`), and only [toTerms]
/// decides what that means.
///
/// An **empty or zero rate means no interest** (`BR-52`, `REQ-1.1`): [isOn] is
/// false, [toTerms] is `null`, and nothing else on the draft matters. That is
/// what keeps the ordinary no-interest debt exactly as quick to enter as it was.
///
/// The **advanced** fields ([compound], [startsFrom], [overdueRateText]) default
/// to what the basic tier already meant, so a draft that never touches them saves
/// the debt it always did (`BR-77` (a)).
class InterestDraft {
  const InterestDraft({
    this.rateText = '',
    this.unit = InterestRateUnit.month,
    this.termMonths,
    this.method = InterestMethod.declining,
    this.compound = false,
    this.compoundAgreed = false,
    this.startsFrom = InterestStart.date,
    this.overdueRateText = '',
    this.overdueUnit = InterestRateUnit.month,
  });

  /// The rate as typed, in **percent**: `2,78` or `2.78` — both separators are
  /// accepted, because a Vietnamese keyboard offers `,` and a phone's number pad
  /// often only `.`.
  final String rateText;
  final InterestRateUnit unit;

  /// Whole months, or `null` when none chosen. Required only once [isOn].
  final int? termMonths;
  final InterestMethod method;

  /// Interest folded into the principal every whole month (`BR-65`). Only with
  /// [InterestMethod.declining].
  final bool compound;

  /// The user ticked "we agreed to this". Without it a compound draft is not
  /// saved — folding interest into principal is exactly the arrangement that may
  /// be void if it was never agreed (`BR-65`). Always false while [compound] is.
  final bool compoundAgreed;

  /// Where interest starts counting (`BR-59`).
  final InterestStart startsFrom;

  /// The overdue rate as typed, in percent — same shape as [rateText]. Empty
  /// means "no separate overdue rate" (`BR-66`).
  final String overdueRateText;
  final InterestRateUnit overdueUnit;

  /// The longest term accepted, in months (50 years). A guard against a typo
  /// like `120000`, not a business rule.
  static const int maxTermMonths = 600;

  /// Whole digits of a percent before the separator — `999%` at most.
  static const int maxRateIntDigits = 3;

  /// Decimal places of a percent: exactly the resolution [InterestTerms.ratePpm]
  /// holds (`0,0001% == 1 ppm`), so nothing typed is ever rounded away.
  static const int maxRateDecimals = 4;

  /// Whether [text] may be typed into the rate field — used by the input
  /// formatter, and identical to what [ratePpm] can read, so the two can never
  /// disagree about what is a legal rate.
  static bool isTypable(String text) => _typable.hasMatch(text);

  // Digits, then optionally one separator and more digits — the whole string, so
  // "2,78912" (five decimals) and "2,,7" are both refused. The limits are the
  // constants above, spliced in, so they cannot drift from this pattern.
  static final RegExp _typable = RegExp(
    r'^\d{0,'
    '$maxRateIntDigits'
    r'}([.,]\d{0,'
    '$maxRateDecimals'
    r'})?$',
  );

  /// The rate in millionths of the unit (`2,78%` → `27800`), or `null` when the
  /// text is not a legal rate. **No `double`**: the digits are read as integers.
  ///
  /// Empty is `0` (no interest), not `null` — an untouched field is a valid
  /// answer.
  int? get ratePpm {
    final text = rateText.trim();
    if (text.isEmpty) return 0;
    if (!isTypable(text)) return null;

    final parts = text.split(RegExp('[.,]'));
    final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]);
    if (whole == null) return null;
    final fractionDigits = parts.length > 1 ? parts[1] : '';
    // 1% is 10 000 ppm, so four decimal places of a percent are whole ppm.
    final fraction = int.parse(
      fractionDigits.padRight(maxRateDecimals, '0').isEmpty
          ? '0'
          : fractionDigits.padRight(maxRateDecimals, '0'),
    );
    return whole * 10000 + fraction;
  }

  /// The text is not a legal rate at all — more than four decimals or garbage
  /// pasted in. Distinct from *zero*, which is legal and means "no interest".
  bool get rateInvalid => ratePpm == null;

  /// A rate above zero was entered, so the interest part of the form is live.
  bool get isOn => (ratePpm ?? 0) > 0;

  // ---------------------------------------------------------------- advanced

  /// The overdue rate in millionths of [overdueUnit]; `0` for an empty field,
  /// `null` when the text is not a legal rate — the same reading as [ratePpm].
  int? get _overdueParsed {
    final text = overdueRateText.trim();
    if (text.isEmpty) return 0;
    return InterestDraft(rateText: text).ratePpm;
  }

  /// The overdue rate text is not a legal rate (a fifth decimal, garbage).
  bool get overdueInvalid => _overdueParsed == null;

  /// A separate overdue rate is in force: typed, above zero, and meaningful —
  /// with interest counted **from the due date** the only rate already *is* the
  /// overdue rate, so there is no second one (`BR-66`, `AC-DEBT-04-55`).
  bool get hasOverdue =>
      startsFrom == InterestStart.date && (_overdueParsed ?? 0) > 0;

  /// The typed overdue rate in millionths of [overdueUnit], or `null` when
  /// [hasOverdue] is false.
  int? get overdueRatePpm => hasOverdue ? _overdueParsed : null;

  /// The overdue rate is above the 20%/year civil cap — a warning, never a block
  /// (`BR-58`, `BR-66`, `AC-DEBT-04-56`).
  bool get overdueExceedsCap =>
      hasOverdue && DebtCalc.exceedsCivilRateCap(_overdueParsed!, overdueUnit);

  /// How many advanced items are switched on — the badge on the button that
  /// opens them (`REQ-6`). Counts what is *on*, valid or not: an item the user
  /// turned on must never vanish from view.
  int get advancedCount =>
      (compound ? 1 : 0) +
      (startsFrom == InterestStart.dueDate ? 1 : 0) +
      (hasOverdue ? 1 : 0);

  /// One short label per advanced item that is on, in a fixed order — the chips
  /// under the button, so what is on is visible with the advanced screen closed
  /// (`REQ-6`, `AC-DEBT-04-42`).
  List<String> summaryChips() => [
    if (compound) 'Lãi kép',
    if (hasOverdue)
      'Quá hạn ${formatRatePpm(_overdueParsed!)}%/'
          '${overdueUnit == InterestRateUnit.month ? 'tháng' : 'năm'}',
    if (startsFrom == InterestStart.dueDate) 'Tính từ hạn trả',
  ];

  /// The sentence saying why the advanced options cannot be saved as they stand,
  /// or `null` when they can. [dueDate] is the form's **Hạn trả**: interest from
  /// the due date is meaningless without one (`REQ-3.1`, `AC-DEBT-04-57`).
  ///
  /// Only asked while [isOn]; with no interest none of it applies.
  String? advancedError(String? dueDate) {
    if (!isOn) return null;
    if (compound && method == InterestMethod.fixed) {
      return 'Lãi kép chỉ đi với cách tính giảm dần. Đổi cách tính hoặc tắt lãi kép.';
    }
    if (compound && !compoundAgreed) {
      return 'Lãi kép cần bạn xác nhận hai bên đã thoả thuận nhập lãi vào gốc.';
    }
    if (overdueInvalid) {
      return 'Lãi quá hạn tối đa $maxRateDecimals số thập phân.';
    }
    if (startsFrom == InterestStart.dueDate && dueDate == null) {
      return dueDateRequired;
    }
    return null;
  }

  /// Interest from the due date, with no due date to count from (`BR-59`,
  /// `AC-DEBT-04-57`). A constant because the form and the advanced screen say
  /// the very same sentence.
  static const String dueDateRequired =
      'Tính lãi từ hạn trả thì khoản cần có Hạn trả. Điền Hạn trả, '
      'hoặc chọn tính từ ngày phát sinh.';

  /// A term is required once interest is on, and only then (`REQ-2.1`).
  bool get termMissing =>
      isOn &&
      (termMonths == null || termMonths! < 1 || termMonths! > maxTermMonths);

  String? get termError =>
      termMissing ? 'Ghi hoặc chọn kỳ hạn từ 1 đến $maxTermMonths tháng' : null;

  /// Everything needed to save, or `null` when interest is off **or** not yet
  /// valid — callers check [isOn], [termMissing] and [advancedError] first to
  /// tell those apart.
  ///
  /// Every advanced condition that lives on the draft is applied here, so a
  /// combination `InterestTerms` would refuse with an assertion never gets that
  /// far: compound needs declining *and* the ticked agreement, and an overdue
  /// rate must be a legal one.
  InterestTerms? toTerms() {
    final ppm = ratePpm;
    if (ppm == null || ppm <= 0 || termMissing) return null;
    if (compound && (method != InterestMethod.declining || !compoundAgreed)) {
      return null;
    }
    if (overdueInvalid) return null;
    return InterestTerms(
      ratePpm: ppm,
      rateUnit: unit,
      method: method,
      termMonths: termMonths!,
      compound: compound,
      startsFrom: startsFrom,
      overdueRatePpm: overdueRatePpm,
      overdueRateUnit: hasOverdue ? overdueUnit : null,
    );
  }

  /// Copy with changes. Two of them carry their consequence, so no caller can
  /// leave the draft in a state the form would have to repair:
  ///
  /// - switching [startsFrom] to the due date **drops** the overdue rate — with
  ///   interest counted from the due date the one rate already is the overdue
  ///   rate (`BR-66`, `AC-DEBT-04-55`);
  /// - switching [compound] off **withdraws** the agreement, so turning it on
  ///   again asks again (`BR-65`).
  InterestDraft copyWith({
    String? rateText,
    InterestRateUnit? unit,
    int? termMonths,
    bool clearTerm = false,
    InterestMethod? method,
    bool? compound,
    bool? compoundAgreed,
    InterestStart? startsFrom,
    String? overdueRateText,
    InterestRateUnit? overdueUnit,
  }) {
    final nextCompound = compound ?? this.compound;
    final nextStart = startsFrom ?? this.startsFrom;
    return InterestDraft(
      rateText: rateText ?? this.rateText,
      unit: unit ?? this.unit,
      termMonths: clearTerm ? null : (termMonths ?? this.termMonths),
      method: method ?? this.method,
      compound: nextCompound,
      compoundAgreed: nextCompound
          ? (compoundAgreed ?? this.compoundAgreed)
          : false,
      startsFrom: nextStart,
      overdueRateText: nextStart == InterestStart.dueDate
          ? ''
          : (overdueRateText ?? this.overdueRateText),
      overdueUnit: overdueUnit ?? this.overdueUnit,
    );
  }

  /// The draft that reproduces [terms] — **in the unit the user entered**, so an
  /// edit screen shows `2,78 % / tháng` again, not `33,36 % / năm` (`BR-64`).
  factory InterestDraft.fromTerms(InterestTerms? terms) {
    if (terms == null) return const InterestDraft();
    return InterestDraft(
      rateText: formatRatePpm(terms.ratePpm),
      unit: terms.rateUnit,
      termMonths: terms.termMonths,
      method: terms.method,
      compound: terms.compound,
      // Terms that were saved are terms that were agreed to.
      compoundAgreed: terms.compound,
      startsFrom: terms.startsFrom,
      overdueRateText: terms.overdueRatePpm == null
          ? ''
          : formatRatePpm(terms.overdueRatePpm!),
      overdueUnit: terms.overdueRateUnit ?? InterestRateUnit.month,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is InterestDraft &&
      other.rateText == rateText &&
      other.unit == unit &&
      other.termMonths == termMonths &&
      other.method == method &&
      other.compound == compound &&
      other.compoundAgreed == compoundAgreed &&
      other.startsFrom == startsFrom &&
      other.overdueRateText == overdueRateText &&
      other.overdueUnit == overdueUnit;

  @override
  int get hashCode => Object.hash(
    rateText,
    unit,
    termMonths,
    method,
    compound,
    compoundAgreed,
    startsFrom,
    overdueRateText,
    overdueUnit,
  );
}

/// `27800` → `2,78`; `20000` → `2`; `12345` → `1,2345`. Trailing zeros of the
/// fraction are dropped and the separator is `,` — for showing a rate back in a
/// field or a sentence. `ppm` is in millionths of the unit, so the percent is
/// `ppm / 10 000`.
String formatRatePpm(int ppm) {
  final whole = ppm ~/ 10000;
  final fraction = (ppm % 10000)
      .toString()
      .padLeft(4, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? '$whole' : '$whole,$fraction';
}

/// The due date after an interest change, and whether the term filled it in.
typedef DueSync = ({String? dueDate, bool fromTerm});

/// What the form's **Hạn trả** should become when the interest draft changes
/// (`REQ-2.3`, `REQ-2.4`) — the one place that decides it, shared by the create
/// and edit screens so they cannot disagree.
///
/// - A term chosen or changed **fills** the due date: [date] plus that many
///   months, the last day of the month when it is shorter.
/// - Interest switched **off** takes back a due date the *term* filled in, but
///   **never** one the user typed: a deadline nobody chose is exactly the fake
///   overdue debt `BR-11` forbids, and one somebody did choose is theirs.
/// - Anything else leaves it alone. In particular, a due date typed **by hand**
///   stays exactly what was typed (`REQ-2.4`) until the term is touched again.
DueSync syncDueDate({
  required InterestDraft before,
  required InterestDraft after,
  required String date,
  required String? dueDate,
  required bool fromTerm,
}) {
  if (!after.isOn) {
    return (dueDate: fromTerm ? null : dueDate, fromTerm: false);
  }
  final months = after.termMonths;
  if (after.termMissing || months == null) {
    return (dueDate: dueDate, fromTerm: fromTerm);
  }
  if (!before.isOn || before.termMonths != months) {
    return (dueDate: DebtCalc.termEnd(date, months), fromTerm: true);
  }
  return (dueDate: dueDate, fromTerm: fromTerm);
}

/// The due date after the debt's own date changes: a term-filled due date follows
/// it (still [draft]'s term after the new date), a hand-typed one does not.
DueSync syncDueDateAfterDateChange({
  required InterestDraft draft,
  required String date,
  required String? dueDate,
  required bool fromTerm,
}) {
  final months = draft.termMonths;
  if (!fromTerm || !draft.isOn || draft.termMissing || months == null) {
    return (dueDate: dueDate, fromTerm: fromTerm);
  }
  return (dueDate: DebtCalc.termEnd(date, months), fromTerm: true);
}
