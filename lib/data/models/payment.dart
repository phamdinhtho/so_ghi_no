import 'package:freezed_annotation/freezed_annotation.dart';

part 'payment.freezed.dart';

/// One repayment against exactly one [Debt].
///
/// Paying a debt off in instalments is the normal case here, not the exception.
/// A payment has no direction of its own — it inherits the parent debt's.
@freezed
abstract class Payment with _$Payment {
  const Payment._();

  const factory Payment({
    required int id,
    required int debtId,

    /// **Đồng, luôn dương.** May exceed the debt's remaining balance
    /// (overpayment is allowed — see `docs/domain_model.md`).
    required int amount,

    /// `yyyy-MM-dd`. May fall after the debt's `dueDate` (late payment).
    required String date,
    String? note,

    /// Epoch millis.
    required int createdAt,
  }) = _Payment;

  factory Payment.fromMap(Map<String, Object?> map) => Payment(
    id: map['id'] as int,
    debtId: map['debt_id'] as int,
    amount: map['amount'] as int,
    date: map['date'] as String,
    note: map['note'] as String?,
    createdAt: map['created_at'] as int,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'debt_id': debtId,
    'amount': amount,
    'date': date,
    'note': note,
    'created_at': createdAt,
  };
}
