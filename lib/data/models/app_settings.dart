import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'payee_account.dart';

part 'app_settings.freezed.dart';

/// Everything in the `settings` key/value table, loaded as one object.
///
/// A single row per key rather than a one-row table with N columns, so adding a
/// setting later needs no migration.
@freezed
abstract class AppSettings with _$AppSettings {
  const AppSettings._();

  const factory AppSettings({
    @Default(ThemeMode.system) ThemeMode themeMode,

    /// Display label only. Every amount in the DB is in one unit — mixing
    /// currencies in one book is out of scope, see `docs/domain_model.md`.
    @Default('VND') String currencyCode,

    /// The user's own bank account, for the QR on a reminder slip
    /// (`BF-SET-03`). `null` means never configured or since cleared — and
    /// `BF-RMD-02` `AF-02` branches on exactly that, still producing a slip,
    /// just without a code.
    PayeeAccount? payee,

    /// `BF-RMD-01`. Off by default, and that is the only defensible default: the
    /// switch turning on is what triggers the permission prompt, so defaulting it
    /// to `true` would have the app asking for a permission the user never went
    /// looking for.
    @Default(false) bool remindersEnabled,

    /// `BF-DEBT-04` `BR-62`. Whether interest figures are **shown** with their exact
    /// 4 decimals. Off by default: most people read a debt in whole đồng, and the
    /// exact figure is one switch away for whoever wants to check the arithmetic.
    /// It changes what is displayed and nothing else — what is calculated, stored
    /// and settled on is identical either way.
    @Default(false) bool showInterestDecimals,
  }) = _AppSettings;

  static const keyThemeMode = 'theme_mode';
  static const keyCurrencyCode = 'currency_code';
  static const keyRemindersEnabled = 'reminders_enabled';
  static const keyShowInterestDecimals = 'show_interest_decimals';

  /// Builds from raw `key -> value` rows. Unknown keys are ignored and missing
  /// keys fall back to the defaults, so a settings row written by a newer build
  /// can't crash an older one.
  factory AppSettings.fromRows(Map<String, String?> rows) => AppSettings(
    themeMode: switch (rows[keyThemeMode]) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    },
    currencyCode: rows[keyCurrencyCode] ?? 'VND',
    // Anything other than the literal 'true' reads as off, so a corrupt or
    // half-written row fails closed — silence rather than surprise alarms.
    remindersEnabled: rows[keyRemindersEnabled] == 'true',
    // Same fail-closed reading: anything but the literal 'true' is off.
    showInterestDecimals: rows[keyShowInterestDecimals] == 'true',
    payee: PayeeAccount.fromRows(rows),
  );

  Map<String, String> toRows() => {
    keyThemeMode: themeMode.name,
    keyCurrencyCode: currencyCode,
    keyRemindersEnabled: remindersEnabled.toString(),
    keyShowInterestDecimals: showInterestDecimals.toString(),
    // Spread rather than three lines here, so that clearing the account stays
    // one decision in one place — see `PayeeAccount.toRows` for why the empty
    // rows have to be written instead of omitted.
    ...PayeeAccount.toRows(payee),
  };
}
