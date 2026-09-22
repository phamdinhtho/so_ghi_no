import 'package:freezed_annotation/freezed_annotation.dart';

import 'debt_direction.dart';
import 'interest_terms.dart';

part 'debt.freezed.dart';

/// One occurrence of debt between the user and a [Contact].
///
/// A debt never changes direction after it's created — a wrongly-entered
/// direction is bad data to correct, not a business operation.
@freezed
abstract class Debt with _$Debt {
  const Debt._();

  const factory Debt({
    required int id,
    required int contactId,
    required DebtDirection direction,

    /// Số tiền gốc, **đồng, luôn dương**. Never `double` — see
    /// `docs/adr/0002-money-as-int.md`.
    required int principal,

    /// Ngày phát sinh, `yyyy-MM-dd`.
    required String date,

    /// Hạn trả, `yyyy-MM-dd`. `null` is valid, common, and means "no
    /// deadline" — never default it to a date, or you invent overdue debts.
    String? dueDate,
    String? note,

    /// Epoch millis.
    required int createdAt,

    /// The interest agreed for this debt; `null` means **none** and the debt
    /// behaves exactly as before interest existed (`BR-52`). Lives in its own
    /// table, so it is **not** part of [toMap]/[fromMap] — `DebtRepository`
    /// attaches it on read and writes it in the same transaction as the debt.
    InterestTerms? interest,
  }) = _Debt;

  factory Debt.fromMap(Map<String, Object?> map) => Debt(
    id: map['id'] as int,
    contactId: map['contact_id'] as int,
    direction: DebtDirection.fromStorage(map['direction'] as String),
    principal: map['principal'] as int,
    date: map['date'] as String,
    dueDate: map['due_date'] as String?,
    note: map['note'] as String?,
    createdAt: map['created_at'] as int,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'contact_id': contactId,
    'direction': direction.storageValue,
    'principal': principal,
    'date': date,
    'due_date': dueDate,
    'note': note,
    'created_at': createdAt,
  };
}
