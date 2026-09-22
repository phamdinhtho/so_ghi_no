// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppSettings {

 ThemeMode get themeMode;/// Display label only. Every amount in the DB is in one unit — mixing
/// currencies in one book is out of scope, see `docs/domain_model.md`.
 String get currencyCode;/// The user's own bank account, for the QR on a reminder slip
/// (`BF-SET-03`). `null` means never configured or since cleared — and
/// `BF-RMD-02` `AF-02` branches on exactly that, still producing a slip,
/// just without a code.
 PayeeAccount? get payee;/// `BF-RMD-01`. Off by default, and that is the only defensible default: the
/// switch turning on is what triggers the permission prompt, so defaulting it
/// to `true` would have the app asking for a permission the user never went
/// looking for.
 bool get remindersEnabled;/// `BF-DEBT-04` `BR-62`. Whether interest figures are **shown** with their exact
/// 4 decimals. Off by default: most people read a debt in whole đồng, and the
/// exact figure is one switch away for whoever wants to check the arithmetic.
/// It changes what is displayed and nothing else — what is calculated, stored
/// and settled on is identical either way.
 bool get showInterestDecimals;
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsCopyWith<AppSettings> get copyWith => _$AppSettingsCopyWithImpl<AppSettings>(this as AppSettings, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettings&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.payee, payee) || other.payee == payee)&&(identical(other.remindersEnabled, remindersEnabled) || other.remindersEnabled == remindersEnabled)&&(identical(other.showInterestDecimals, showInterestDecimals) || other.showInterestDecimals == showInterestDecimals));
}


@override
int get hashCode => Object.hash(runtimeType,themeMode,currencyCode,payee,remindersEnabled,showInterestDecimals);

@override
String toString() {
  return 'AppSettings(themeMode: $themeMode, currencyCode: $currencyCode, payee: $payee, remindersEnabled: $remindersEnabled, showInterestDecimals: $showInterestDecimals)';
}


}

/// @nodoc
abstract mixin class $AppSettingsCopyWith<$Res>  {
  factory $AppSettingsCopyWith(AppSettings value, $Res Function(AppSettings) _then) = _$AppSettingsCopyWithImpl;
@useResult
$Res call({
 ThemeMode themeMode, String currencyCode, PayeeAccount? payee, bool remindersEnabled, bool showInterestDecimals
});


$PayeeAccountCopyWith<$Res>? get payee;

}
/// @nodoc
class _$AppSettingsCopyWithImpl<$Res>
    implements $AppSettingsCopyWith<$Res> {
  _$AppSettingsCopyWithImpl(this._self, this._then);

  final AppSettings _self;
  final $Res Function(AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? themeMode = null,Object? currencyCode = null,Object? payee = freezed,Object? remindersEnabled = null,Object? showInterestDecimals = null,}) {
  return _then(_self.copyWith(
themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as ThemeMode,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,payee: freezed == payee ? _self.payee : payee // ignore: cast_nullable_to_non_nullable
as PayeeAccount?,remindersEnabled: null == remindersEnabled ? _self.remindersEnabled : remindersEnabled // ignore: cast_nullable_to_non_nullable
as bool,showInterestDecimals: null == showInterestDecimals ? _self.showInterestDecimals : showInterestDecimals // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayeeAccountCopyWith<$Res>? get payee {
    if (_self.payee == null) {
    return null;
  }

  return $PayeeAccountCopyWith<$Res>(_self.payee!, (value) {
    return _then(_self.copyWith(payee: value));
  });
}
}


/// Adds pattern-matching-related methods to [AppSettings].
extension AppSettingsPatterns on AppSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ThemeMode themeMode,  String currencyCode,  PayeeAccount? payee,  bool remindersEnabled,  bool showInterestDecimals)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.themeMode,_that.currencyCode,_that.payee,_that.remindersEnabled,_that.showInterestDecimals);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ThemeMode themeMode,  String currencyCode,  PayeeAccount? payee,  bool remindersEnabled,  bool showInterestDecimals)  $default,) {final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that.themeMode,_that.currencyCode,_that.payee,_that.remindersEnabled,_that.showInterestDecimals);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ThemeMode themeMode,  String currencyCode,  PayeeAccount? payee,  bool remindersEnabled,  bool showInterestDecimals)?  $default,) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.themeMode,_that.currencyCode,_that.payee,_that.remindersEnabled,_that.showInterestDecimals);case _:
  return null;

}
}

}

/// @nodoc


class _AppSettings extends AppSettings {
  const _AppSettings({this.themeMode = ThemeMode.system, this.currencyCode = 'VND', this.payee, this.remindersEnabled = false, this.showInterestDecimals = false}): super._();
  

@override@JsonKey() final  ThemeMode themeMode;
/// Display label only. Every amount in the DB is in one unit — mixing
/// currencies in one book is out of scope, see `docs/domain_model.md`.
@override@JsonKey() final  String currencyCode;
/// The user's own bank account, for the QR on a reminder slip
/// (`BF-SET-03`). `null` means never configured or since cleared — and
/// `BF-RMD-02` `AF-02` branches on exactly that, still producing a slip,
/// just without a code.
@override final  PayeeAccount? payee;
/// `BF-RMD-01`. Off by default, and that is the only defensible default: the
/// switch turning on is what triggers the permission prompt, so defaulting it
/// to `true` would have the app asking for a permission the user never went
/// looking for.
@override@JsonKey() final  bool remindersEnabled;
/// `BF-DEBT-04` `BR-62`. Whether interest figures are **shown** with their exact
/// 4 decimals. Off by default: most people read a debt in whole đồng, and the
/// exact figure is one switch away for whoever wants to check the arithmetic.
/// It changes what is displayed and nothing else — what is calculated, stored
/// and settled on is identical either way.
@override@JsonKey() final  bool showInterestDecimals;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsCopyWith<_AppSettings> get copyWith => __$AppSettingsCopyWithImpl<_AppSettings>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettings&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.payee, payee) || other.payee == payee)&&(identical(other.remindersEnabled, remindersEnabled) || other.remindersEnabled == remindersEnabled)&&(identical(other.showInterestDecimals, showInterestDecimals) || other.showInterestDecimals == showInterestDecimals));
}


@override
int get hashCode => Object.hash(runtimeType,themeMode,currencyCode,payee,remindersEnabled,showInterestDecimals);

@override
String toString() {
  return 'AppSettings(themeMode: $themeMode, currencyCode: $currencyCode, payee: $payee, remindersEnabled: $remindersEnabled, showInterestDecimals: $showInterestDecimals)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsCopyWith<$Res> implements $AppSettingsCopyWith<$Res> {
  factory _$AppSettingsCopyWith(_AppSettings value, $Res Function(_AppSettings) _then) = __$AppSettingsCopyWithImpl;
@override @useResult
$Res call({
 ThemeMode themeMode, String currencyCode, PayeeAccount? payee, bool remindersEnabled, bool showInterestDecimals
});


@override $PayeeAccountCopyWith<$Res>? get payee;

}
/// @nodoc
class __$AppSettingsCopyWithImpl<$Res>
    implements _$AppSettingsCopyWith<$Res> {
  __$AppSettingsCopyWithImpl(this._self, this._then);

  final _AppSettings _self;
  final $Res Function(_AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? themeMode = null,Object? currencyCode = null,Object? payee = freezed,Object? remindersEnabled = null,Object? showInterestDecimals = null,}) {
  return _then(_AppSettings(
themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as ThemeMode,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,payee: freezed == payee ? _self.payee : payee // ignore: cast_nullable_to_non_nullable
as PayeeAccount?,remindersEnabled: null == remindersEnabled ? _self.remindersEnabled : remindersEnabled // ignore: cast_nullable_to_non_nullable
as bool,showInterestDecimals: null == showInterestDecimals ? _self.showInterestDecimals : showInterestDecimals // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayeeAccountCopyWith<$Res>? get payee {
    if (_self.payee == null) {
    return null;
  }

  return $PayeeAccountCopyWith<$Res>(_self.payee!, (value) {
    return _then(_self.copyWith(payee: value));
  });
}
}

// dart format on
