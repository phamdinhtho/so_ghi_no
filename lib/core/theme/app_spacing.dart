/// 4pt spacing scale. Use these instead of bare numbers so spacing stays
/// consistent and greppable.
///
/// Every step is one of `so_cham_cong`'s (`s1`…`s12`) — the two apps share a
/// grid, so a card ported between them lands on the same rhythm instead of
/// drifting two pixels.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;

  /// The gutter of a screen and the gap between stacked cards.
  ///
  /// Sits between [lg] and [xl] because it is the one step the ecosystem uses
  /// for page-level breathing room, and 16 there felt like a list, not a page.
  static const double page = 20;

  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;

  /// Horizontal padding for every screen body.
  static const double screenH = page;

  /// Minimum tap target, regardless of the visual size of the thing tapped.
  static const double minTapTarget = 48;

  /// Height of a button or input — the tap-target floor, made explicit so a
  /// control and its neighbours line up rather than each finding its own height.
  static const double controlH = minTapTarget;

  /// Height of the bottom nav bar, excluding the device's safe-area inset.
  static const double bottomNavH = 64;

  /// Height of the app bar. Taller than Material's 56 so a 22px title has room
  /// to sit on its own optical line.
  static const double appBarH = 60;

  /// Extra bottom padding for a scrolling list that sits under a floating
  /// action button: the FAB's 56px plus its 16px margin, rounded up so the last
  /// row clears it with room to spare instead of peeking out from underneath.
  static const double fabClearance = 80;
}

abstract final class AppRadius {
  /// Chips, badges, small tints.
  static const double sm = 8;

  /// Inputs and buttons.
  static const double md = 12;

  /// Cards.
  ///
  /// Bumped from 12 when the two apps were aligned: a 12px card with a shadow
  /// reads as a tile, a 20px one reads as a surface, and the ecosystem is built
  /// out of surfaces.
  static const double lg = 20;

  /// Bottom sheets and dialogs — the things that float over everything else.
  static const double xl = 28;

  /// Fully rounded. Anything taller than 2× this is a stadium, not a circle.
  static const double full = 999;
}
