import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// The app's two themes.
///
/// Anything a widget needs must come from here — a literal `Color(0xFF...)` or
/// an inline `TextStyle` outside `core/theme/` is a review finding, because it's
/// invisible to the dark-theme pass.
///
/// Surfaces, neutrals, type and geometry are shared with `so_cham_cong` so the
/// two apps read as one product. What is **not** shared is the accent: that app
/// is green, and green here means "phải thu". Borrowing its brand colour would
/// have put a green Save button next to a green receivable amount and emptied
/// the colour of its meaning, so the accent stays indigo and the family
/// resemblance is carried by everything else.
abstract final class AppTheme {
  static const _primaryLight = Color(0xFF3B4CB8);
  static const _primaryDark = Color(0xFFA9B4F5);

  static ThemeData get light => _build(
    brightness: Brightness.light,
    scheme: const ColorScheme.light(
      primary: _primaryLight,
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFE4E8FB),
      onPrimaryContainer: Color(0xFF152063),
      // Defined explicitly, and this is not optional. `NavigationBar` paints its
      // selected-tab pill with `secondaryContainer`, so leaving the secondary
      // family out meant Material filled it with its own default teal — a colour
      // that appears nowhere in this app's tokens, and one in the green family
      // that the design system reserves for "phải thu". The nav bar shipped teal
      // in both themes until a screenshot caught it.
      secondary: Color(0xFF4A5AA8),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFE4E8FB),
      onSecondaryContainer: Color(0xFF152063),
      surface: AppNeutral.n0,
      onSurface: AppNeutral.n900,
      surfaceContainerHighest: AppNeutral.n100,
      onSurfaceVariant: AppNeutral.n600,
      inverseSurface: AppNeutral.n900,
      onInverseSurface: AppNeutral.n50,
      // Deliberately NOT the same red as AppSemanticColors.payable: a failed
      // form field must not read as "you owe money".
      error: Color(0xFF8E1D6B),
      onError: Color(0xFFFFFFFF),
      outline: AppNeutral.n200,
      outlineVariant: AppNeutral.n100,
      shadow: AppNeutral.n950,
    ),
    background: AppNeutral.n50,
    semantic: AppSemanticColors.light,
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    scheme: const ColorScheme.dark(
      primary: _primaryDark,
      onPrimary: Color(0xFF152063),
      primaryContainer: Color(0xFF2A357F),
      onPrimaryContainer: Color(0xFFE4E8FB),
      // See the light scheme for why the secondary family must be spelled out.
      secondary: Color(0xFFB9C2F7),
      onSecondary: Color(0xFF1F2A6B),
      secondaryContainer: Color(0xFF2A357F),
      onSecondaryContainer: Color(0xFFE4E8FB),
      surface: AppNeutral.n900,
      onSurface: Color(0xFFF2F5F4),
      surfaceContainerHighest: AppNeutral.n800,
      onSurfaceVariant: Color(0xFF8B9793),
      inverseSurface: Color(0xFFF2F5F4),
      onInverseSurface: AppNeutral.n900,
      error: Color(0xFFF5A9D6),
      onError: Color(0xFF3D0028),
      outline: Color(0xFF2F3432),
      outlineVariant: Color(0xFF232927),
      shadow: Color(0xFF000000),
    ),
    background: AppNeutral.n950,
    semantic: AppSemanticColors.dark,
  );

  /// Status-bar and nav-bar icon styling per theme.
  ///
  /// Note the counter-intuitive naming: `Brightness.dark` means **dark icons**,
  /// i.e. the style for a light background. Declaring this is not optional —
  /// Material pickers (`showDatePicker`) push their own overlay style while open
  /// and never restore it, so without a value pinned on `AppBarTheme` the status
  /// bar stays wrong until the app is restarted.
  static const SystemUiOverlayStyle overlayForLightTheme = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static const SystemUiOverlayStyle overlayForDarkTheme = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static SystemUiOverlayStyle overlayFor(Brightness brightness) =>
      brightness == Brightness.dark
      ? overlayForDarkTheme
      : overlayForLightTheme;

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required Color background,
    required AppSemanticColors semantic,
  }) {
    // One border definition for every text field in the app. Call sites must
    // NOT pass their own `border:` — an inline `OutlineInputBorder()` silently
    // overrides this with the Material default radius and the forms stop
    // matching each other.
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: semantic.outline),
    );

    // Buttons share one shape and one minimum height (the tap-target floor).
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    const buttonMinSize = Size(64, AppSpacing.controlH);
    final buttonTextStyle = AppTypography.textTheme.labelLarge;

    final textTheme = AppTypography.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: AppTypography.fontFamily,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      extensions: <ThemeExtension<dynamic>>[semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSpacing.appBarH,
        titleSpacing: AppSpacing.sm,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
        // Re-applied on every AppBar build, which is what restores the status
        // bar after a Material picker has closed. See [overlayForLightTheme].
        systemOverlayStyle: overlayFor(brightness),
      ),
      // Cards sit on `background` as their own surface, lifted by a soft shadow
      // and outlined with the *subtle* border — three weak cues rather than one
      // strong one, which is what keeps a list of them from reading as a grid of
      // boxes. `AppCard` is the widget that paints them; this theme only covers
      // the bare `Card`s Material creates on its own.
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: semantic.outlineSubtle),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: semantic.outline,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: semantic.onSurfaceMuted,
        ),
        iconColor: semantic.onSurfaceMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        // Kept tight on purpose. Material adds this above *and* below the
        // content, so a two-line `RadioListTile` grows by twice whatever is set
        // here — 12 turned the Cài đặt options into a list you had to scroll to
        // see three of.
        minVerticalPadding: AppSpacing.sm,
      ),
      // The bar is a surface sitting on `background`, like the cards above it.
      // The selected pill is `secondaryContainer` — see the scheme comment for
      // why that role must stay pinned to the indigo container.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        height: AppSpacing.bottomNavH,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final base = textTheme.labelSmall!;
          return states.contains(WidgetState.selected)
              ? base.copyWith(color: scheme.onSurface)
              : base.copyWith(
                  color: semantic.onSurfaceMuted,
                  fontWeight: FontWeight.w500,
                );
        }),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.onSecondaryContainer
                : semantic.onSurfaceMuted,
          ),
        ),
      ),
      // The FAB is the one action allowed a real shadow (see the design
      // skill) — kept low so it reads as "raised", not "floating away".
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        highlightElevation: 4,
        extendedTextStyle: textTheme.labelLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonMinSize,
          shape: buttonShape,
          textStyle: buttonTextStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonMinSize,
          shape: buttonShape,
          side: BorderSide(color: semantic.outline),
          textStyle: buttonTextStyle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: buttonTextStyle),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        isDense: true,
        // Filled, not hollow: on the app background a hollow field is an empty
        // rectangle, while a filled one reads as somewhere to put something.
        //
        // `surface`, not `surfaceSunken`, and that choice is forced. Fields in
        // this app appear in two places — on a screen (background) and inside a
        // sheet (surface) — so no single fill can stand out in both. Sunken
        // would be exactly the screen background and vanish there; surface at
        // least lifts on a screen, and inside a sheet the outline still draws
        // the box. The border is what makes either case legible, which is why
        // it is never optional here.
        filled: true,
        fillColor: scheme.surface,
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: semantic.onSurfaceFaint,
        ),
        labelStyle: textTheme.bodyLarge?.copyWith(
          color: semantic.onSurfaceMuted,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleMedium,
        contentTextStyle: textTheme.bodyLarge?.copyWith(
          color: semantic.onSurfaceMuted,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        modalBackgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        showDragHandle: true,
        dragHandleColor: semantic.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : semantic.outline,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      // Filter chips are pills, like the status badges — the two are the only
      // small tinted labels in the app and there is no reason for them to be
      // different shapes. Material's default here is a 8px rounded rectangle,
      // which read as a third kind of surface next to the badges and the cards.
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surface,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onPrimaryContainer,
        ),
        checkmarkColor: scheme.onPrimaryContainer,
        side: BorderSide(color: semantic.outline),
        showCheckmark: true,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}
