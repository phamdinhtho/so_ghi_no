import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/context_ext.dart';

/// How a card separates itself from what is behind it.
enum AppCardVariant {
  /// A surface lifted off the app background — the default, and what almost
  /// every card in the app is.
  raised,

  /// A recessed panel *inside* another card. Carries no shadow and no border,
  /// because it is not floating above anything; it is a dent in a surface that
  /// is already floating.
  sunken,
}

/// The app's card surface.
///
/// Replaces bare Material `Card`, which can only express elevation as a single
/// blurred drop shadow. The shared look across this app and `so_cham_cong` is a
/// **two-layer** shadow — a wide soft one for depth plus a tight one at the
/// contact edge — and that needs a `BoxDecoration`, so it lives in a widget
/// rather than in `CardTheme`.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.variant = AppCardVariant.raised,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final AppCardVariant variant;

  /// Pass `EdgeInsets.zero` when the content runs to the card's edge — a row of
  /// cells split by a full-bleed `Divider`, for instance.
  final EdgeInsetsGeometry padding;

  /// Makes the whole card one tap target. Prefer this over wrapping the card in
  /// an `InkWell` yourself — see the ripple note in [build].
  final VoidCallback? onTap;

  /// Secondary action, usually a context menu. Never the only way to reach
  /// something: a long press is undiscoverable on its own.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadius.lg);

    final isSunken = variant == AppCardVariant.sunken;
    final background = isSunken ? colors.surfaceSunken : context.scheme.surface;
    final border = isSunken ? null : Border.all(color: colors.outlineSubtle);
    final shadow = isSunken ? null : colors.shadowCard;

    Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(borderRadius: radius, border: border),
      child: child,
    );

    if (onTap != null || onLongPress != null) {
      content = InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: radius,
        child: content,
      );
    }

    // A ripple has to be painted ON the card, not under it — and the `Material`
    // below is what makes that possible, so it is here **even when the card
    // itself is not tappable**.
    //
    // The obvious shape — an ink effect above `Container(color: ...)` — sends
    // the splash to the nearest enclosing `Material`, which is the screen
    // background, and the opaque container then covers it. The touch feedback
    // vanishes and nothing anywhere reports an error. That bites a plain card
    // too: the Tổng quan summary has no tap of its own but holds two tappable
    // cells, and those need a clipped surface to ripple onto. Hence `Material`
    // first (it owns the fill and the clip), the ink inside it, and the shadow
    // outside on a `DecoratedBox`, since `Material` would clip that away.
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: shadow),
      child: Material(
        color: background,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}
