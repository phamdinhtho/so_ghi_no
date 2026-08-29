import 'package:flutter/material.dart';

/// Type scale.
///
/// **Be Vietnam Pro**, bundled in `assets/fonts` — the same family, the same
/// sizes and the same weights as `so_cham_cong`. Type is the loudest signal that
/// two apps come from one place, louder than colour: a user who never notices
/// the palette will notice that the numbers are shaped differently.
///
/// It is bundled rather than fetched through `google_fonts` because this app is
/// offline-only (`docs/adr/0003-offline-only.md`); a font downloaded on first
/// run would be the single network request in an app whose whole premise is that
/// it makes none.
///
/// The scale is the ecosystem's, mapped onto Material's slots by **role**, not
/// by name — `bodyMedium` here is that system's `caption`, because that is what
/// the app actually uses it for:
///
/// | slot           | ecosystem name   | size/line |
/// |----------------|------------------|-----------|
/// | `titleLarge`   | `title`          | 22/28     |
/// | `titleMedium`  | `headline`       | 17/24     |
/// | `bodyLarge`    | `body`           | 15/22     |
/// | `bodyMedium`   | `caption`        | 13/18     |
/// | `labelLarge`   | `bodySemibold`   | 15/22     |
/// | `labelMedium`  | `captionSemibold`| 13/18     |
/// | `labelSmall`   | `micro`          | 11/14     |
///
/// **Every slot the app uses must be defined here.** Material fills an omitted
/// one with its own baseline, and that used to leave `bodySmall`, `titleSmall`
/// and `displaySmall` — 25 call sites between them — rendering at Material's
/// sizes while everything around them followed the design system. Nothing warns
/// you: the text just renders. It only became visible once the scale moved and
/// an undefined `titleSmall` (Material's 14) ended up *smaller* than a defined
/// `bodyLarge` (15), inverting the hierarchy in every dialog that used both.
abstract final class AppTypography {
  static const fontFamily = 'BeVietnamPro';

  /// Fixed-width digits. Without this, digit widths vary and a column of
  /// amounts visibly jitters as the numbers change — the cheapest polish bug to
  /// avoid in an app that is mostly columns of money.
  static const _tabular = <FontFeature>[FontFeature.tabularFigures()];

  static const textTheme = TextTheme(
    // The slip's remaining amount (`reminder_slip_card`). Tabular, like every
    // other money style — it is an amount, and it sits on a fixed 360px slip
    // where Material's 36px default had no room to spare.
    displaySmall: TextStyle(
      fontSize: 28,
      height: 34 / 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.56,
      fontFeatures: _tabular,
    ),
    titleLarge: TextStyle(
      fontSize: 22,
      height: 28 / 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.22,
    ),
    titleMedium: TextStyle(
      fontSize: 17,
      height: 24 / 17,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: TextStyle(
      fontSize: 15,
      height: 22 / 15,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(fontSize: 15, height: 22 / 15),
    bodyMedium: TextStyle(fontSize: 13, height: 18 / 13),
    // An extra step the sibling app has no equivalent for, and this one needs:
    // Sổ Ghi Nợ carries far more explanatory prose (what an import will
    // overwrite, why changing currency does not convert anything). Dropping it
    // to `micro` (11) to match the ecosystem would shrink text people have to
    // read before agreeing to something.
    bodySmall: TextStyle(fontSize: 12, height: 16 / 12),
    labelLarge: TextStyle(
      fontSize: 15,
      height: 22 / 15,
      fontWeight: FontWeight.w600,
    ),
    labelMedium: TextStyle(
      fontSize: 13,
      height: 18 / 13,
      fontWeight: FontWeight.w600,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      height: 14 / 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.44,
    ),
  );

  /// The single headline balance on Tổng quan. One per screen, maximum.
  static const displayMoney = TextStyle(
    fontSize: 34,
    height: 40 / 34,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.68,
    fontFeatures: _tabular,
  );

  /// Amount on a debt row or detail header.
  static const moneyLarge = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    fontFeatures: _tabular,
  );

  /// Amount in a dense list.
  ///
  /// Semibold at body size rather than bold: in a list every row is an amount,
  /// so bolding all of them just makes the list heavier without making any one
  /// number easier to find.
  static const moneyMedium = TextStyle(
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );
}
