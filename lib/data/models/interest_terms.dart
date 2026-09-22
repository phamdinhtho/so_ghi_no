import 'package:freezed_annotation/freezed_annotation.dart';

part 'interest_terms.freezed.dart';

/// The unit the user typed the interest rate in — kept so the debt shows back
/// **exactly as entered** (`BR-64`). Year is always 12 × month when calculating.
enum InterestRateUnit {
  month,
  year;

  /// Stored as text, not an index, so a reordered enum can't silently
  /// reinterpret existing rows.
  String get storageValue => name;

  static InterestRateUnit fromStorage(String value) => switch (value) {
    'month' => InterestRateUnit.month,
    'year' => InterestRateUnit.year,
    _ => throw ArgumentError.value(
      value,
      'value',
      'Đơn vị lãi suất không hợp lệ',
    ),
  };
}

/// Which principal the daily interest is charged on — `BR-53`.
///
/// *Lãi kép* (`BR-65`) is **not** a third value here: it is [InterestTerms.compound]
/// on top of [declining], because it only ever means "declining, and the interest
/// is folded into the principal each month". Two enums' worth of state in one
/// value would make "compound and fixed" representable, and it is not a thing.
enum InterestMethod {
  /// *Giảm dần theo nợ hiện tại*: charged on the principal still outstanding,
  /// so paying principal lowers later interest.
  declining,

  /// *Cố định trên dư nợ ban đầu*: charged on the original principal until the
  /// debt is settled, whatever has been paid.
  fixed;

  String get storageValue => name;

  static InterestMethod fromStorage(String value) => switch (value) {
    'declining' => InterestMethod.declining,
    'fixed' => InterestMethod.fixed,
    _ => throw ArgumentError.value(
      value,
      'value',
      'Cách tính lãi không hợp lệ',
    ),
  };
}

/// The day interest starts counting from — `BR-59`.
enum InterestStart {
  /// From the day the debt arose: ordinary interest on a loan. The default.
  date,

  /// From the day **after** the due date: interest that is only a penalty for
  /// paying late (*lãi phạt trễ*).
  dueDate;

  /// `date` / `due_date` — the column's spelling, not the Dart name.
  String get storageValue => switch (this) {
    InterestStart.date => 'date',
    InterestStart.dueDate => 'due_date',
  };

  static InterestStart fromStorage(String value) => switch (value) {
    'date' => InterestStart.date,
    'due_date' => InterestStart.dueDate,
    _ => throw ArgumentError.value(
      value,
      'value',
      'Mốc bắt đầu tính lãi không hợp lệ',
    ),
  };
}

/// The interest agreed for one [Debt]. **Absent means no interest** — a debt
/// with no row here behaves exactly as it did before this feature existed
/// (`BR-52`, `docs/adr/0005-interest-model.md`).
///
/// It has no life outside a debt, so it carries no `debtId`: the debt owns it.
/// It is only ever the *terms*; accrued interest is derived by
/// `DebtCalc.interestBalance` and never stored (`BR-55`).
///
/// The advanced fields ([compound], [startsFrom], [overdueRatePpm]) default to the
/// plain behaviour, so a debt that never opens the advanced screen is unchanged
/// (`BR-77` (a)). Their **invariants are asserted here**, not left to whoever
/// builds a value, because each one is a combination that has no meaning and would
/// otherwise reach `DebtCalc` and be calculated anyway.
@Freezed()
abstract class InterestTerms with _$InterestTerms {
  const InterestTerms._();

  @Assert(
    '!compound || method == InterestMethod.declining',
    'Lãi kép chỉ đi với cách tính giảm dần (BR-65)',
  )
  @Assert(
    '(overdueRatePpm == null) == (overdueRateUnit == null)',
    'Lãi suất quá hạn và đơn vị của nó đi đôi với nhau',
  )
  @Assert(
    'overdueRatePpm == null || overdueRatePpm > 0',
    'Lãi suất quá hạn phải dương; để trống là không có (BR-66)',
  )
  @Assert(
    'overdueRatePpm == null || startsFrom == InterestStart.date',
    'Mốc từ hạn trả thì lãi suất duy nhất đã là lãi quá hạn (BR-66)',
  )
  const factory InterestTerms({
    /// The rate in **millionths of the user's unit**: `1_000_000` is 100%, so
    /// 2,78% is `27_800`. An `int`, never a `double` (ADR-0002); 4 decimal
    /// places of a percent is exactly the resolution this holds.
    required int ratePpm,
    required InterestRateUnit rateUnit,
    required InterestMethod method,

    /// The loan term in whole months, `>= 1`. It fills the due date and drives
    /// the projected interest; it does not stop interest running (`BR-63`).
    required int termMonths,

    /// *Lãi kép*: interest reaching each whole month is **folded into the
    /// principal**, so the next month charges interest on it too (`BR-65`). Only
    /// with [InterestMethod.declining]. Saving it means the user confirmed both
    /// sides agreed to it — the confirmation is a gate on the form, not a column.
    @Default(false) bool compound,

    /// Where interest starts (`BR-59`). [InterestStart.dueDate] needs the debt to
    /// have a due date — the form refuses to save it otherwise.
    @Default(InterestStart.date) InterestStart startsFrom,

    /// A separate rate for the time **after** the due date (`BR-66`), in the unit
    /// of [overdueRateUnit]; `null` means interest simply carries on at [ratePpm].
    int? overdueRatePpm,
    InterestRateUnit? overdueRateUnit,
  }) = _InterestTerms;

  factory InterestTerms.fromMap(Map<String, Object?> map) {
    final overdueUnit = map['overdue_rate_unit'] as String?;
    return InterestTerms(
      ratePpm: map['rate_ppm'] as int,
      rateUnit: InterestRateUnit.fromStorage(map['rate_unit'] as String),
      method: InterestMethod.fromStorage(map['method'] as String),
      termMonths: map['term_months'] as int,
      // A row from before v3 has none of these keys: defaults are the old behaviour.
      compound: (map['compound'] as int? ?? 0) == 1,
      startsFrom: InterestStart.fromStorage(
        map['starts_from'] as String? ?? 'date',
      ),
      overdueRatePpm: map['overdue_rate_ppm'] as int?,
      overdueRateUnit: overdueUnit == null
          ? null
          : InterestRateUnit.fromStorage(overdueUnit),
    );
  }

  /// Columns of `interest_terms` **except** `debt_id` and `created_at`, which
  /// the repository owns.
  Map<String, Object?> toMap() => {
    'rate_ppm': ratePpm,
    'rate_unit': rateUnit.storageValue,
    'method': method.storageValue,
    'term_months': termMonths,
    'compound': compound ? 1 : 0,
    'starts_from': startsFrom.storageValue,
    'overdue_rate_ppm': overdueRatePpm,
    'overdue_rate_unit': overdueRateUnit?.storageValue,
  };
}
