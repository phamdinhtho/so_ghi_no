// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'payee_account.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PayeeAccount {

/// NAPAS BIN of the bank, 6 digits. Looked up in `bank_directory.dart`.
 String get bankBin;/// Digits and letters only — separators are stripped at the input
/// (`BF-SET-03` `EC-01`), because the QR payload rejects them.
 String get accountNumber;/// Printed beside the QR so the payer can confirm who they are paying
/// (`BR-26`). Optional in the model on purpose: a row written by an older
/// build, or one the user skipped, must not make the settings screen
/// unreadable. The form still asks for it — without a name the text beside
/// the code loses the part a human can actually verify.
 String get holderName;
/// Create a copy of PayeeAccount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayeeAccountCopyWith<PayeeAccount> get copyWith => _$PayeeAccountCopyWithImpl<PayeeAccount>(this as PayeeAccount, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayeeAccount&&(identical(other.bankBin, bankBin) || other.bankBin == bankBin)&&(identical(other.accountNumber, accountNumber) || other.accountNumber == accountNumber)&&(identical(other.holderName, holderName) || other.holderName == holderName));
}


@override
int get hashCode => Object.hash(runtimeType,bankBin,accountNumber,holderName);

@override
String toString() {
  return 'PayeeAccount(bankBin: $bankBin, accountNumber: $accountNumber, holderName: $holderName)';
}


}

/// @nodoc
abstract mixin class $PayeeAccountCopyWith<$Res>  {
  factory $PayeeAccountCopyWith(PayeeAccount value, $Res Function(PayeeAccount) _then) = _$PayeeAccountCopyWithImpl;
@useResult
$Res call({
 String bankBin, String accountNumber, String holderName
});




}
/// @nodoc
class _$PayeeAccountCopyWithImpl<$Res>
    implements $PayeeAccountCopyWith<$Res> {
  _$PayeeAccountCopyWithImpl(this._self, this._then);

  final PayeeAccount _self;
  final $Res Function(PayeeAccount) _then;

/// Create a copy of PayeeAccount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bankBin = null,Object? accountNumber = null,Object? holderName = null,}) {
  return _then(_self.copyWith(
bankBin: null == bankBin ? _self.bankBin : bankBin // ignore: cast_nullable_to_non_nullable
as String,accountNumber: null == accountNumber ? _self.accountNumber : accountNumber // ignore: cast_nullable_to_non_nullable
as String,holderName: null == holderName ? _self.holderName : holderName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PayeeAccount].
extension PayeeAccountPatterns on PayeeAccount {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayeeAccount value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayeeAccount() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayeeAccount value)  $default,){
final _that = this;
switch (_that) {
case _PayeeAccount():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayeeAccount value)?  $default,){
final _that = this;
switch (_that) {
case _PayeeAccount() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String bankBin,  String accountNumber,  String holderName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayeeAccount() when $default != null:
return $default(_that.bankBin,_that.accountNumber,_that.holderName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String bankBin,  String accountNumber,  String holderName)  $default,) {final _that = this;
switch (_that) {
case _PayeeAccount():
return $default(_that.bankBin,_that.accountNumber,_that.holderName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String bankBin,  String accountNumber,  String holderName)?  $default,) {final _that = this;
switch (_that) {
case _PayeeAccount() when $default != null:
return $default(_that.bankBin,_that.accountNumber,_that.holderName);case _:
  return null;

}
}

}

/// @nodoc


class _PayeeAccount extends PayeeAccount {
  const _PayeeAccount({required this.bankBin, required this.accountNumber, this.holderName = ''}): super._();
  

/// NAPAS BIN of the bank, 6 digits. Looked up in `bank_directory.dart`.
@override final  String bankBin;
/// Digits and letters only — separators are stripped at the input
/// (`BF-SET-03` `EC-01`), because the QR payload rejects them.
@override final  String accountNumber;
/// Printed beside the QR so the payer can confirm who they are paying
/// (`BR-26`). Optional in the model on purpose: a row written by an older
/// build, or one the user skipped, must not make the settings screen
/// unreadable. The form still asks for it — without a name the text beside
/// the code loses the part a human can actually verify.
@override@JsonKey() final  String holderName;

/// Create a copy of PayeeAccount
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayeeAccountCopyWith<_PayeeAccount> get copyWith => __$PayeeAccountCopyWithImpl<_PayeeAccount>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayeeAccount&&(identical(other.bankBin, bankBin) || other.bankBin == bankBin)&&(identical(other.accountNumber, accountNumber) || other.accountNumber == accountNumber)&&(identical(other.holderName, holderName) || other.holderName == holderName));
}


@override
int get hashCode => Object.hash(runtimeType,bankBin,accountNumber,holderName);

@override
String toString() {
  return 'PayeeAccount(bankBin: $bankBin, accountNumber: $accountNumber, holderName: $holderName)';
}


}

/// @nodoc
abstract mixin class _$PayeeAccountCopyWith<$Res> implements $PayeeAccountCopyWith<$Res> {
  factory _$PayeeAccountCopyWith(_PayeeAccount value, $Res Function(_PayeeAccount) _then) = __$PayeeAccountCopyWithImpl;
@override @useResult
$Res call({
 String bankBin, String accountNumber, String holderName
});




}
/// @nodoc
class __$PayeeAccountCopyWithImpl<$Res>
    implements _$PayeeAccountCopyWith<$Res> {
  __$PayeeAccountCopyWithImpl(this._self, this._then);

  final _PayeeAccount _self;
  final $Res Function(_PayeeAccount) _then;

/// Create a copy of PayeeAccount
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bankBin = null,Object? accountNumber = null,Object? holderName = null,}) {
  return _then(_PayeeAccount(
bankBin: null == bankBin ? _self.bankBin : bankBin // ignore: cast_nullable_to_non_nullable
as String,accountNumber: null == accountNumber ? _self.accountNumber : accountNumber // ignore: cast_nullable_to_non_nullable
as String,holderName: null == holderName ? _self.holderName : holderName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
