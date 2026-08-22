import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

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
  }) = _AppSettings;

  static const keyThemeMode = 'theme_mode';
  static const keyCurrencyCode = 'currency_code';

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
  );

  Map<String, String> toRows() => {
    keyThemeMode: themeMode.name,
    keyCurrencyCode: currencyCode,
  };
}
