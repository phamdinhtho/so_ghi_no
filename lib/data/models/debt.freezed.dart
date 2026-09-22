// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'debt.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Debt {

 int get id; int get contactId; DebtDirection get direction;/// Số tiền gốc, **đồng, luôn dương**. Never `double` — see
/// `docs/adr/0002-money-as-int.md`.
 int get principal;/// Ngày phát sinh, `yyyy-MM-dd`.
 String get date;/// Hạn trả, `yyyy-MM-dd`. `null` is valid, common, and means "no
/// deadline" — never default it to a date, or you invent overdue debts.
 String? get dueDate; String? get note;/// Epoch millis.
 int get createdAt;/// The interest agreed for this debt; `null` means **none** and the debt
/// behaves exactly as before interest existed (`BR-52`). Lives in its own
/// table, so it is **not** part of [toMap]/[fromMap] — `DebtRepository`
/// attaches it on read and writes it in the same transaction as the debt.
 InterestTerms? get interest;
/// Create a copy of Debt
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DebtCopyWith<Debt> get copyWith => _$DebtCopyWithImpl<Debt>(this as Debt, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Debt&&(identical(other.id, id) || other.id == id)&&(identical(other.contactId, contactId) || other.contactId == contactId)&&(identical(other.direction, direction) || other.direction == direction)&&(identical(other.principal, principal) || other.principal == principal)&&(identical(other.date, date) || other.date == date)&&(identical(other.dueDate, dueDate) || other.dueDate == dueDate)&&(identical(other.note, note) || other.note == note)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.interest, interest) || other.interest == interest));
}


@override
int get hashCode => Object.hash(runtimeType,id,contactId,direction,principal,date,dueDate,note,createdAt,interest);

@override
String toString() {
  return 'Debt(id: $id, contactId: $contactId, direction: $direction, principal: $principal, date: $date, dueDate: $dueDate, note: $note, createdAt: $createdAt, interest: $interest)';
}


}

/// @nodoc
abstract mixin class $DebtCopyWith<$Res>  {
  factory $DebtCopyWith(Debt value, $Res Function(Debt) _then) = _$DebtCopyWithImpl;
@useResult
$Res call({
 int id, int contactId, DebtDirection direction, int principal, String date, String? dueDate, String? note, int createdAt, InterestTerms? interest
});


$InterestTermsCopyWith<$Res>? get interest;

}
/// @nodoc
class _$DebtCopyWithImpl<$Res>
    implements $DebtCopyWith<$Res> {
  _$DebtCopyWithImpl(this._self, this._then);

  final Debt _self;
  final $Res Function(Debt) _then;

/// Create a copy of Debt
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? contactId = null,Object? direction = null,Object? principal = null,Object? date = null,Object? dueDate = freezed,Object? note = freezed,Object? createdAt = null,Object? interest = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,contactId: null == contactId ? _self.contactId : contactId // ignore: cast_nullable_to_non_nullable
as int,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as DebtDirection,principal: null == principal ? _self.principal : principal // ignore: cast_nullable_to_non_nullable
as int,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,dueDate: freezed == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,interest: freezed == interest ? _self.interest : interest // ignore: cast_nullable_to_non_nullable
as InterestTerms?,
  ));
}
/// Create a copy of Debt
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InterestTermsCopyWith<$Res>? get interest {
    if (_self.interest == null) {
    return null;
  }

  return $InterestTermsCopyWith<$Res>(_self.interest!, (value) {
    return _then(_self.copyWith(interest: value));
  });
}
}


/// Adds pattern-matching-related methods to [Debt].
extension DebtPatterns on Debt {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Debt value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Debt() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Debt value)  $default,){
final _that = this;
switch (_that) {
case _Debt():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Debt value)?  $default,){
final _that = this;
switch (_that) {
case _Debt() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  int contactId,  DebtDirection direction,  int principal,  String date,  String? dueDate,  String? note,  int createdAt,  InterestTerms? interest)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Debt() when $default != null:
return $default(_that.id,_that.contactId,_that.direction,_that.principal,_that.date,_that.dueDate,_that.note,_that.createdAt,_that.interest);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  int contactId,  DebtDirection direction,  int principal,  String date,  String? dueDate,  String? note,  int createdAt,  InterestTerms? interest)  $default,) {final _that = this;
switch (_that) {
case _Debt():
return $default(_that.id,_that.contactId,_that.direction,_that.principal,_that.date,_that.dueDate,_that.note,_that.createdAt,_that.interest);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  int contactId,  DebtDirection direction,  int principal,  String date,  String? dueDate,  String? note,  int createdAt,  InterestTerms? interest)?  $default,) {final _that = this;
switch (_that) {
case _Debt() when $default != null:
return $default(_that.id,_that.contactId,_that.direction,_that.principal,_that.date,_that.dueDate,_that.note,_that.createdAt,_that.interest);case _:
  return null;

}
}

}

/// @nodoc


class _Debt extends Debt {
  const _Debt({required this.id, required this.contactId, required this.direction, required this.principal, required this.date, this.dueDate, this.note, required this.createdAt, this.interest}): super._();
  

@override final  int id;
@override final  int contactId;
@override final  DebtDirection direction;
/// Số tiền gốc, **đồng, luôn dương**. Never `double` — see
/// `docs/adr/0002-money-as-int.md`.
@override final  int principal;
/// Ngày phát sinh, `yyyy-MM-dd`.
@override final  String date;
/// Hạn trả, `yyyy-MM-dd`. `null` is valid, common, and means "no
/// deadline" — never default it to a date, or you invent overdue debts.
@override final  String? dueDate;
@override final  String? note;
/// Epoch millis.
@override final  int createdAt;
/// The interest agreed for this debt; `null` means **none** and the debt
/// behaves exactly as before interest existed (`BR-52`). Lives in its own
/// table, so it is **not** part of [toMap]/[fromMap] — `DebtRepository`
/// attaches it on read and writes it in the same transaction as the debt.
@override final  InterestTerms? interest;

/// Create a copy of Debt
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DebtCopyWith<_Debt> get copyWith => __$DebtCopyWithImpl<_Debt>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Debt&&(identical(other.id, id) || other.id == id)&&(identical(other.contactId, contactId) || other.contactId == contactId)&&(identical(other.direction, direction) || other.direction == direction)&&(identical(other.principal, principal) || other.principal == principal)&&(identical(other.date, date) || other.date == date)&&(identical(other.dueDate, dueDate) || other.dueDate == dueDate)&&(identical(other.note, note) || other.note == note)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.interest, interest) || other.interest == interest));
}


@override
int get hashCode => Object.hash(runtimeType,id,contactId,direction,principal,date,dueDate,note,createdAt,interest);

@override
String toString() {
  return 'Debt(id: $id, contactId: $contactId, direction: $direction, principal: $principal, date: $date, dueDate: $dueDate, note: $note, createdAt: $createdAt, interest: $interest)';
}


}

/// @nodoc
abstract mixin class _$DebtCopyWith<$Res> implements $DebtCopyWith<$Res> {
  factory _$DebtCopyWith(_Debt value, $Res Function(_Debt) _then) = __$DebtCopyWithImpl;
@override @useResult
$Res call({
 int id, int contactId, DebtDirection direction, int principal, String date, String? dueDate, String? note, int createdAt, InterestTerms? interest
});


@override $InterestTermsCopyWith<$Res>? get interest;

}
/// @nodoc
class __$DebtCopyWithImpl<$Res>
    implements _$DebtCopyWith<$Res> {
  __$DebtCopyWithImpl(this._self, this._then);

  final _Debt _self;
  final $Res Function(_Debt) _then;

/// Create a copy of Debt
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? contactId = null,Object? direction = null,Object? principal = null,Object? date = null,Object? dueDate = freezed,Object? note = freezed,Object? createdAt = null,Object? interest = freezed,}) {
  return _then(_Debt(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,contactId: null == contactId ? _self.contactId : contactId // ignore: cast_nullable_to_non_nullable
as int,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as DebtDirection,principal: null == principal ? _self.principal : principal // ignore: cast_nullable_to_non_nullable
as int,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,dueDate: freezed == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,interest: freezed == interest ? _self.interest : interest // ignore: cast_nullable_to_non_nullable
as InterestTerms?,
  ));
}

/// Create a copy of Debt
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InterestTermsCopyWith<$Res>? get interest {
    if (_self.interest == null) {
    return null;
  }

  return $InterestTermsCopyWith<$Res>(_self.interest!, (value) {
    return _then(_self.copyWith(interest: value));
  });
}
}

// dart format on
