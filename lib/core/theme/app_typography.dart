import 'package:flutter/material.dart';

/// Type scale.
///
/// System font (Roboto) — it has full Vietnamese diacritic coverage, so no font
/// asset is bundled. Be Vietnam Pro is the intended upgrade but is **not** here
/// yet; don't reference it until a spec adds the files.
abstract final class AppTypography {
  /// Fixed-width digits. Without this, digit widths vary and a column of
  /// amounts visibly jitters as the numbers change — the cheapest polish bug to
  /// avoid in an app that is mostly columns of money.
  static const _tabular = <FontFeature>[FontFeature.tabularFigures()];

  static const textTheme = TextTheme(
    titleLarge: TextStyle(
      fontSize: 22,
      height: 28 / 22,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: TextStyle(
      fontSize: 17,
      height: 24 / 17,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(fontSize: 16, height: 24 / 16),
    bodyMedium: TextStyle(fontSize: 14, height: 20 / 14),
    labelMedium: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w500,
    ),
  );

  /// The single headline balance on Tổng quan. One per screen, maximum.
  static const displayMoney = TextStyle(
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );

  /// Amount on a debt row or detail header.
  static const moneyLarge = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );

  /// Amount in a dense list.
  static const moneyMedium = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );
}
