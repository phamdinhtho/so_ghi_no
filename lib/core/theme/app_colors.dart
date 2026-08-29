import 'package:flutter/material.dart';

/// The neutral ramp, shared with `so_cham_cong` — the two apps are one product
/// family and their greys must be the same greys.
///
/// These are **not** pure greys: every step carries a trace of green, so a card
/// on the app background reads as one warm-neutral system rather than two
/// unrelated whites. Copied verbatim rather than approximated, on purpose — a
/// "close enough" neutral is exactly the drift that makes two apps look related
/// but not identical, which reads worse than either extreme.
abstract final class AppNeutral {
  static const n0 = Color(0xFFFFFFFF);
  static const n50 = Color(0xFFF6F8F7);
  static const n100 = Color(0xFFEEF1F0);
  static const n200 = Color(0xFFE1E6E4);
  static const n300 = Color(0xFFC9D1CE);
  static const n400 = Color(0xFFA6B1AD);
  static const n500 = Color(0xFF7D8985);
  static const n600 = Color(0xFF5B6663);
  static const n700 = Color(0xFF414A47);
  static const n800 = Color(0xFF272E2C);
  static const n900 = Color(0xFF181D1B);
  static const n950 = Color(0xFF101413);
}

/// Semantic colours this app needs that Material's [ColorScheme] has no slot
/// for.
///
/// In this app green and red are **data, not decoration**: they mean "phải thu"
/// and "phải trả". That's why the brand [ColorScheme.primary] is indigo — a
/// green primary button sitting next to a green receivable amount destroys the
/// meaning. See `.claude/skills/so-ghi-no-design/SKILL.md`.
///
/// The hues are the ecosystem's — `so_cham_cong`'s brand green, its danger red,
/// its warning amber, its info blue — so both apps speak one colour vocabulary.
/// The **steps** are darker here than that app uses them on light backgrounds.
/// There a warning colour tints a calendar cell; here it is the text of a badge
/// telling someone a debt is late, and text needs 4.5:1. Every value below
/// clears AA on the card surface, on the app background, and on its own badge
/// tint — the three places each one actually lands.
///
/// Light and dark differ per role on purpose. The light receivable green is too
/// dark to read on a dark surface and the dark one fails contrast on white, so
/// there is no single value per role.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.receivable,
    required this.payable,
    required this.settled,
    required this.overdue,
    required this.dueSoon,
    required this.onSurfaceMuted,
    required this.onSurfaceFaint,
    required this.outline,
    required this.outlineSubtle,
    required this.surfaceSunken,
    required this.statusTintAlpha,
    required this.shadowCard,
    required this.shadowRaised,
  });

  /// Họ nợ mình — phải thu.
  final Color receivable;

  /// Mình nợ họ — phải trả.
  final Color payable;

  /// Đã tất toán.
  final Color settled;

  /// Quá hạn. Wins over [settled]/[payable] when both apply.
  final Color overdue;

  /// **Sắp tới hạn** (`BR-37`).
  ///
  /// Deliberately a different **hue** from [overdue], not a lighter shade of it.
  /// Two tints of one colour is the hardest distinction to make at badge size,
  /// and the whole point of this state is that it is **not** the other one — a
  /// user who reads "sắp tới hạn" as "quá hạn" gets the wrong sentence out of it.
  ///
  /// The ecosystem's info blue rather than a second warm tone: green and red are
  /// **data** here (phải thu / phải trả) and amber is already overdue, so an
  /// informational state has to sit outside all three. It is also darker and
  /// cooler than the brand indigo, which would read as something to tap.
  final Color dueSoon;

  /// Secondary text: labels, dates, counts.
  final Color onSurfaceMuted;

  /// Tertiary text — placeholders and disabled labels only.
  ///
  /// Below AA on purpose and therefore **never** for anything a user has to
  /// read: it exists so a hint inside an empty field can recede without being
  /// mistaken for a value that is already filled in.
  final Color onSurfaceFaint;

  /// Borders that carry structure — dividers between rows, input outlines.
  final Color outline;

  /// The hairline around a card that already has a shadow.
  ///
  /// Separate from [outline] because a card is now separated by *three* cues at
  /// once (surface colour, shadow, border), and a full-strength border on top of
  /// the other two draws a box around everything.
  final Color outlineSubtle;

  /// Recessed fill — the inside of a text field, a sunken sub-panel.
  final Color surfaceSunken;

  /// Opacity used when a status colour becomes a badge background.
  ///
  /// A token rather than a literal at the call site because it is a **contrast**
  /// decision, not a taste one: the badge label is the same hue at full
  /// strength, so raising this pushes label and background together until the
  /// text stops clearing AA. These two values are the highest that keep every
  /// role in this class at 4.5:1 against its own tint.
  final double statusTintAlpha;

  /// The resting elevation of a card.
  final List<BoxShadow> shadowCard;

  /// Sheets, dialogs, and anything that floats over content.
  final List<BoxShadow> shadowRaised;

  static const light = AppSemanticColors(
    receivable: Color(0xFF0C7A4B),
    payable: Color(0xFFC1373E),
    settled: AppNeutral.n600,
    overdue: Color(0xFF96600A),
    dueSoon: Color(0xFF2C6AB6),
    onSurfaceMuted: AppNeutral.n600,
    onSurfaceFaint: AppNeutral.n400,
    outline: AppNeutral.n200,
    outlineSubtle: AppNeutral.n100,
    surfaceSunken: AppNeutral.n50,
    statusTintAlpha: 0.10,
    shadowCard: [
      BoxShadow(color: Color(0x0A101413), blurRadius: 12, offset: Offset(0, 4)),
      BoxShadow(color: Color(0x0A101413), blurRadius: 2, offset: Offset(0, 1)),
    ],
    shadowRaised: [
      BoxShadow(
        color: Color(0x1A101413),
        blurRadius: 28,
        offset: Offset(0, 10),
      ),
      BoxShadow(color: Color(0x0F101413), blurRadius: 6, offset: Offset(0, 2)),
    ],
  );

  static const dark = AppSemanticColors(
    receivable: Color(0xFF38BD80),
    payable: Color(0xFFF3767B),
    settled: AppNeutral.n400,
    overdue: Color(0xFFF0B23F),
    dueSoon: Color(0xFF5D9BE6),
    onSurfaceMuted: Color(0xFF8B9793),
    onSurfaceFaint: Color(0xFF616C68),
    outline: Color(0xFF2F3432),
    outlineSubtle: Color(0xFF232927),
    surfaceSunken: Color(0xFF0B0E0D),
    // Higher than light: a tint has to lift further off a dark surface before it
    // reads as a filled pill at all.
    statusTintAlpha: 0.16,
    // Shadows barely register on a near-black background, so dark leans on the
    // surface steps instead and keeps only enough to define an edge.
    shadowCard: [
      BoxShadow(color: Color(0x4D000000), blurRadius: 2, offset: Offset(0, 1)),
    ],
    shadowRaised: [
      BoxShadow(color: Color(0x73000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
  );

  @override
  AppSemanticColors copyWith({
    Color? receivable,
    Color? payable,
    Color? settled,
    Color? overdue,
    Color? dueSoon,
    Color? onSurfaceMuted,
    Color? onSurfaceFaint,
    Color? outline,
    Color? outlineSubtle,
    Color? surfaceSunken,
    double? statusTintAlpha,
    List<BoxShadow>? shadowCard,
    List<BoxShadow>? shadowRaised,
  }) {
    return AppSemanticColors(
      receivable: receivable ?? this.receivable,
      payable: payable ?? this.payable,
      settled: settled ?? this.settled,
      overdue: overdue ?? this.overdue,
      dueSoon: dueSoon ?? this.dueSoon,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      onSurfaceFaint: onSurfaceFaint ?? this.onSurfaceFaint,
      outline: outline ?? this.outline,
      outlineSubtle: outlineSubtle ?? this.outlineSubtle,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      statusTintAlpha: statusTintAlpha ?? this.statusTintAlpha,
      shadowCard: shadowCard ?? this.shadowCard,
      shadowRaised: shadowRaised ?? this.shadowRaised,
    );
  }

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      receivable: Color.lerp(receivable, other.receivable, t)!,
      payable: Color.lerp(payable, other.payable, t)!,
      settled: Color.lerp(settled, other.settled, t)!,
      overdue: Color.lerp(overdue, other.overdue, t)!,
      dueSoon: Color.lerp(dueSoon, other.dueSoon, t)!,
      onSurfaceMuted: Color.lerp(onSurfaceMuted, other.onSurfaceMuted, t)!,
      onSurfaceFaint: Color.lerp(onSurfaceFaint, other.onSurfaceFaint, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineSubtle: Color.lerp(outlineSubtle, other.outlineSubtle, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      statusTintAlpha:
          statusTintAlpha + (other.statusTintAlpha - statusTintAlpha) * t,
      shadowCard: BoxShadow.lerpList(shadowCard, other.shadowCard, t)!,
      shadowRaised: BoxShadow.lerpList(shadowRaised, other.shadowRaised, t)!,
    );
  }
}

/// Identity colours for contact avatars, picked by `contact.colorIndex`.
///
/// The one place in this app where a colour carries **no** meaning — it only
/// distinguishes one person from another. Deliberately excludes anything close
/// to [AppSemanticColors.receivable] or [AppSemanticColors.payable] so an avatar
/// can never be misread as a direction.
const avatarPalette = <Color>[
  Color(0xFF3B4CB8),
  Color(0xFF7B5EA7),
  Color(0xFF0F7B8A),
  Color(0xFF8A6D3B),
  Color(0xFF5C6BC0),
  Color(0xFF00695C),
  Color(0xFF6D4C41),
  Color(0xFF455A64),
];
