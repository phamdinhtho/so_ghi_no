import 'package:flutter/material.dart';

/// Semantic colours this app needs that Material's [ColorScheme] has no slot
/// for.
///
/// In this app green and red are **data, not decoration**: they mean "phải thu"
/// and "phải trả". That's why the brand [ColorScheme.primary] is indigo — a
/// green primary button sitting next to a green receivable amount destroys the
/// meaning. See `.claude/skills/so-ghi-no-design/SKILL.md`.
///
/// The values differ between light and dark on purpose. The light-theme
/// receivable green is too dark to read on a dark surface and the dark-theme one
/// fails contrast on white, so there is no single value per role.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.receivable,
    required this.payable,
    required this.settled,
    required this.overdue,
    required this.onSurfaceMuted,
    required this.outline,
  });

  /// Họ nợ mình — phải thu.
  final Color receivable;

  /// Mình nợ họ — phải trả.
  final Color payable;

  /// Đã tất toán.
  final Color settled;

  /// Quá hạn. Wins over [settled]/[payable] when both apply.
  final Color overdue;

  /// Secondary text: labels, dates, counts.
  final Color onSurfaceMuted;

  /// Borders and dividers.
  final Color outline;

  static const light = AppSemanticColors(
    receivable: Color(0xFF0E8A5F),
    payable: Color(0xFFB3261E),
    settled: Color(0xFF6B7280),
    overdue: Color(0xFFB45309),
    onSurfaceMuted: Color(0xFF5C6070),
    outline: Color(0xFFD8DBE4),
  );

  static const dark = AppSemanticColors(
    receivable: Color(0xFF3DD68C),
    payable: Color(0xFFFF8A80),
    settled: Color(0xFF9CA3AF),
    overdue: Color(0xFFFBBF24),
    onSurfaceMuted: Color(0xFFA0A5B4),
    outline: Color(0xFF333845),
  );

  @override
  AppSemanticColors copyWith({
    Color? receivable,
    Color? payable,
    Color? settled,
    Color? overdue,
    Color? onSurfaceMuted,
    Color? outline,
  }) {
    return AppSemanticColors(
      receivable: receivable ?? this.receivable,
      payable: payable ?? this.payable,
      settled: settled ?? this.settled,
      overdue: overdue ?? this.overdue,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      outline: outline ?? this.outline,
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
      onSurfaceMuted: Color.lerp(onSurfaceMuted, other.onSurfaceMuted, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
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
