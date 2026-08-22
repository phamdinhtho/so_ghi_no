import 'package:freezed_annotation/freezed_annotation.dart';

part 'contact.freezed.dart';

/// A person the user has a debt relationship with.
///
/// Deliberately not named `Debtor`/`Creditor`: the same person can owe the user
/// on one debt and be owed on another, at the same time. See
/// `docs/domain_model.md`.
@freezed
abstract class Contact with _$Contact {
  const Contact._();

  const factory Contact({
    required int id,
    required String name,
    String? phone,
    String? note,

    /// Index into `avatarPalette` — identity only, carries no meaning.
    required int colorIndex,

    /// Epoch millis.
    required int createdAt,
  }) = _Contact;

  factory Contact.fromMap(Map<String, Object?> map) => Contact(
    id: map['id'] as int,
    name: map['name'] as String,
    phone: map['phone'] as String?,
    note: map['note'] as String?,
    colorIndex: map['color_index'] as int,
    createdAt: map['created_at'] as int,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'phone': phone,
    'note': note,
    'color_index': colorIndex,
    'created_at': createdAt,
  };
}
