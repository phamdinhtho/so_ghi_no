/// 4pt spacing scale. Use these instead of bare numbers so spacing stays
/// consistent and greppable.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Horizontal padding for every screen body.
  static const double screenH = lg;

  /// Minimum tap target, regardless of the visual size of the thing tapped.
  static const double minTapTarget = 48;
}

abstract final class AppRadius {
  /// Chips, badges.
  static const double sm = 8;

  /// Cards, inputs, buttons.
  static const double md = 12;

  /// Bottom sheets, dialogs.
  static const double lg = 20;
}
