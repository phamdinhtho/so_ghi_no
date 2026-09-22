// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'interest_terms.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InterestTerms {

/// The rate in **millionths of the user's unit**: `1_000_000` is 100%, so
/// 2,78% is `27_800`. An `int`, never a `double` (ADR-0002); 4 decimal
/// places of a percent is exactly the resolution this holds.
 int get ratePpm; InterestRateUnit get rateUnit; InterestMethod get method;/// The loan term in whole months, `>= 1`. It fills the due date and drives
/// the projected interest; it does not stop interest running (`BR-63`).
 int get termMonths;/// *Lãi kép*: interest reaching each whole month is **folded into the
/// principal**, so the next month charges interest on it too (`BR-65`). Only
/// with [InterestMethod.declining]. Saving it means the user confirmed both
/// sides agreed to it — the confirmation is a gate on the form, not a column.
 bool get compound;/// Where interest starts (`BR-59`). [InterestStart.dueDate] needs the debt to
/// have a due date — the form refuses to save it otherwise.
 InterestStart get startsFrom;/// A separate rate for the time **after** the due date (`BR-66`), in the unit
/// of [overdueRateUnit]; `null` means interest simply carries on at [ratePpm].
 int? get overdueRatePpm; InterestRateUnit? get overdueRateUnit;
/// Create a copy of InterestTerms
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InterestTermsCopyWith<InterestTerms> get copyWith => _$InterestTermsCopyWithImpl<InterestTerms>(this as InterestTerms, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InterestTerms&&(identical(other.ratePpm, ratePpm) || other.ratePpm == ratePpm)&&(identical(other.rateUnit, rateUnit) || other.rateUnit == rateUnit)&&(identical(other.method, method) || other.method == method)&&(identical(other.termMonths, termMonths) || other.termMonths == termMonths)&&(identical(other.compound, compound) || other.compound == compound)&&(identical(other.startsFrom, startsFrom) || other.startsFrom == startsFrom)&&(identical(other.overdueRatePpm, overdueRatePpm) || other.overdueRatePpm == overdueRatePpm)&&(identical(other.overdueRateUnit, overdueRateUnit) || other.overdueRateUnit == overdueRateUnit));
}


@override
int get hashCode => Object.hash(runtimeType,ratePpm,rateUnit,method,termMonths,compound,startsFrom,overdueRatePpm,overdueRateUnit);

@override
String toString() {
  return 'InterestTerms(ratePpm: $ratePpm, rateUnit: $rateUnit, method: $method, termMonths: $termMonths, compound: $compound, startsFrom: $startsFrom, overdueRatePpm: $overdueRatePpm, overdueRateUnit: $overdueRateUnit)';
}


}

/// @nodoc
abstract mixin class $InterestTermsCopyWith<$Res>  {
  factory $InterestTermsCopyWith(InterestTerms value, $Res Function(InterestTerms) _then) = _$InterestTermsCopyWithImpl;
@useResult
$Res call({
 int ratePpm, InterestRateUnit rateUnit, InterestMethod method, int termMonths, bool compound, InterestStart startsFrom, int? overdueRatePpm, InterestRateUnit? overdueRateUnit
});




}
/// @nodoc
class _$InterestTermsCopyWithImpl<$Res>
    implements $InterestTermsCopyWith<$Res> {
  _$InterestTermsCopyWithImpl(this._self, this._then);

  final InterestTerms _self;
  final $Res Function(InterestTerms) _then;

/// Create a copy of InterestTerms
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ratePpm = null,Object? rateUnit = null,Object? method = null,Object? termMonths = null,Object? compound = null,Object? startsFrom = null,Object? overdueRatePpm = freezed,Object? overdueRateUnit = freezed,}) {
  return _then(_self.copyWith(
ratePpm: null == ratePpm ? _self.ratePpm : ratePpm // ignore: cast_nullable_to_non_nullable
as int,rateUnit: null == rateUnit ? _self.rateUnit : rateUnit // ignore: cast_nullable_to_non_nullable
as InterestRateUnit,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as InterestMethod,termMonths: null == termMonths ? _self.termMonths : termMonths // ignore: cast_nullable_to_non_nullable
as int,compound: null == compound ? _self.compound : compound // ignore: cast_nullable_to_non_nullable
as bool,startsFrom: null == startsFrom ? _self.startsFrom : startsFrom // ignore: cast_nullable_to_non_nullable
as InterestStart,overdueRatePpm: freezed == overdueRatePpm ? _self.overdueRatePpm : overdueRatePpm // ignore: cast_nullable_to_non_nullable
as int?,overdueRateUnit: freezed == overdueRateUnit ? _self.overdueRateUnit : overdueRateUnit // ignore: cast_nullable_to_non_nullable
as InterestRateUnit?,
  ));
}

}


/// Adds pattern-matching-related methods to [InterestTerms].
extension InterestTermsPatterns on InterestTerms {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InterestTerms value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InterestTerms() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InterestTerms value)  $default,){
final _that = this;
switch (_that) {
case _InterestTerms():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InterestTerms value)?  $default,){
final _that = this;
switch (_that) {
case _InterestTerms() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int ratePpm,  InterestRateUnit rateUnit,  InterestMethod method,  int termMonths,  bool compound,  InterestStart startsFrom,  int? overdueRatePpm,  InterestRateUnit? overdueRateUnit)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InterestTerms() when $default != null:
return $default(_that.ratePpm,_that.rateUnit,_that.method,_that.termMonths,_that.compound,_that.startsFrom,_that.overdueRatePpm,_that.overdueRateUnit);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int ratePpm,  InterestRateUnit rateUnit,  InterestMethod method,  int termMonths,  bool compound,  InterestStart startsFrom,  int? overdueRatePpm,  InterestRateUnit? overdueRateUnit)  $default,) {final _that = this;
switch (_that) {
case _InterestTerms():
return $default(_that.ratePpm,_that.rateUnit,_that.method,_that.termMonths,_that.compound,_that.startsFrom,_that.overdueRatePpm,_that.overdueRateUnit);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int ratePpm,  InterestRateUnit rateUnit,  InterestMethod method,  int termMonths,  bool compound,  InterestStart startsFrom,  int? overdueRatePpm,  InterestRateUnit? overdueRateUnit)?  $default,) {final _that = this;
switch (_that) {
case _InterestTerms() when $default != null:
return $default(_that.ratePpm,_that.rateUnit,_that.method,_that.termMonths,_that.compound,_that.startsFrom,_that.overdueRatePpm,_that.overdueRateUnit);case _:
  return null;

}
}

}

/// @nodoc


class _InterestTerms extends InterestTerms {
  const _InterestTerms({required this.ratePpm, required this.rateUnit, required this.method, required this.termMonths, this.compound = false, this.startsFrom = InterestStart.date, this.overdueRatePpm, this.overdueRateUnit}): assert(!compound || method == InterestMethod.declining, 'Lãi kép chỉ đi với cách tính giảm dần (BR-65)'),assert((overdueRatePpm == null) == (overdueRateUnit == null), 'Lãi suất quá hạn và đơn vị của nó đi đôi với nhau'),assert(overdueRatePpm == null || overdueRatePpm > 0, 'Lãi suất quá hạn phải dương; để trống là không có (BR-66)'),assert(overdueRatePpm == null || startsFrom == InterestStart.date, 'Mốc từ hạn trả thì lãi suất duy nhất đã là lãi quá hạn (BR-66)'),super._();
  

/// The rate in **millionths of the user's unit**: `1_000_000` is 100%, so
/// 2,78% is `27_800`. An `int`, never a `double` (ADR-0002); 4 decimal
/// places of a percent is exactly the resolution this holds.
@override final  int ratePpm;
@override final  InterestRateUnit rateUnit;
@override final  InterestMethod method;
/// The loan term in whole months, `>= 1`. It fills the due date and drives
/// the projected interest; it does not stop interest running (`BR-63`).
@override final  int termMonths;
/// *Lãi kép*: interest reaching each whole month is **folded into the
/// principal**, so the next month charges interest on it too (`BR-65`). Only
/// with [InterestMethod.declining]. Saving it means the user confirmed both
/// sides agreed to it — the confirmation is a gate on the form, not a column.
@override@JsonKey() final  bool compound;
/// Where interest starts (`BR-59`). [InterestStart.dueDate] needs the debt to
/// have a due date — the form refuses to save it otherwise.
@override@JsonKey() final  InterestStart startsFrom;
/// A separate rate for the time **after** the due date (`BR-66`), in the unit
/// of [overdueRateUnit]; `null` means interest simply carries on at [ratePpm].
@override final  int? overdueRatePpm;
@override final  InterestRateUnit? overdueRateUnit;

/// Create a copy of InterestTerms
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InterestTermsCopyWith<_InterestTerms> get copyWith => __$InterestTermsCopyWithImpl<_InterestTerms>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InterestTerms&&(identical(other.ratePpm, ratePpm) || other.ratePpm == ratePpm)&&(identical(other.rateUnit, rateUnit) || other.rateUnit == rateUnit)&&(identical(other.method, method) || other.method == method)&&(identical(other.termMonths, termMonths) || other.termMonths == termMonths)&&(identical(other.compound, compound) || other.compound == compound)&&(identical(other.startsFrom, startsFrom) || other.startsFrom == startsFrom)&&(identical(other.overdueRatePpm, overdueRatePpm) || other.overdueRatePpm == overdueRatePpm)&&(identical(other.overdueRateUnit, overdueRateUnit) || other.overdueRateUnit == overdueRateUnit));
}


@override
int get hashCode => Object.hash(runtimeType,ratePpm,rateUnit,method,termMonths,compound,startsFrom,overdueRatePpm,overdueRateUnit);

@override
String toString() {
  return 'InterestTerms(ratePpm: $ratePpm, rateUnit: $rateUnit, method: $method, termMonths: $termMonths, compound: $compound, startsFrom: $startsFrom, overdueRatePpm: $overdueRatePpm, overdueRateUnit: $overdueRateUnit)';
}


}

/// @nodoc
abstract mixin class _$InterestTermsCopyWith<$Res> implements $InterestTermsCopyWith<$Res> {
  factory _$InterestTermsCopyWith(_InterestTerms value, $Res Function(_InterestTerms) _then) = __$InterestTermsCopyWithImpl;
@override @useResult
$Res call({
 int ratePpm, InterestRateUnit rateUnit, InterestMethod method, int termMonths, bool compound, InterestStart startsFrom, int? overdueRatePpm, InterestRateUnit? overdueRateUnit
});




}
/// @nodoc
class __$InterestTermsCopyWithImpl<$Res>
    implements _$InterestTermsCopyWith<$Res> {
  __$InterestTermsCopyWithImpl(this._self, this._then);

  final _InterestTerms _self;
  final $Res Function(_InterestTerms) _then;

/// Create a copy of InterestTerms
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ratePpm = null,Object? rateUnit = null,Object? method = null,Object? termMonths = null,Object? compound = null,Object? startsFrom = null,Object? overdueRatePpm = freezed,Object? overdueRateUnit = freezed,}) {
  return _then(_InterestTerms(
ratePpm: null == ratePpm ? _self.ratePpm : ratePpm // ignore: cast_nullable_to_non_nullable
as int,rateUnit: null == rateUnit ? _self.rateUnit : rateUnit // ignore: cast_nullable_to_non_nullable
as InterestRateUnit,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as InterestMethod,termMonths: null == termMonths ? _self.termMonths : termMonths // ignore: cast_nullable_to_non_nullable
as int,compound: null == compound ? _self.compound : compound // ignore: cast_nullable_to_non_nullable
as bool,startsFrom: null == startsFrom ? _self.startsFrom : startsFrom // ignore: cast_nullable_to_non_nullable
as InterestStart,overdueRatePpm: freezed == overdueRatePpm ? _self.overdueRatePpm : overdueRatePpm // ignore: cast_nullable_to_non_nullable
as int?,overdueRateUnit: freezed == overdueRateUnit ? _self.overdueRateUnit : overdueRateUnit // ignore: cast_nullable_to_non_nullable
as InterestRateUnit?,
  ));
}


}

// dart format on
