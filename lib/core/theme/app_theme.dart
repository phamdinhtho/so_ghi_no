import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// The app's two themes.
///
/// Anything a widget needs must come from here — a literal `Color(0xFF...)` or
/// an inline `TextStyle` outside `core/theme/` is a review finding, because it's
/// invisible to the dark-theme pass.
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
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF1A1C23),
      surfaceContainerHighest: Color(0xFFECEEF4),
      // Deliberately NOT the same red as AppSemanticColors.payable: a failed
      // form field must not read as "you owe money".
      error: Color(0xFF8E1D6B),
      onError: Color(0xFFFFFFFF),
      outline: Color(0xFFD8DBE4),
    ),
    background: const Color(0xFFF6F7FB),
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
      surface: Color(0xFF1B1E26),
      onSurface: Color(0xFFE7E9EE),
      surfaceContainerHighest: Color(0xFF252932),
      error: Color(0xFFF5A9D6),
      onError: Color(0xFF3D0028),
      outline: Color(0xFF333845),
    ),
    background: const Color(0xFF12141A),
    semantic: AppSemanticColors.dark,
  );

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
    const buttonMinSize = Size(64, AppSpacing.minTapTarget);
    final buttonTextStyle = AppTypography.textTheme.bodyLarge!.copyWith(
      fontWeight: FontWeight.w600,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: AppTypography.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      extensions: <ThemeExtension<dynamic>>[semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      // Cards are separated from the background by surface colour + a 1px
      // outline, not a shadow — see the design skill's guidelines.
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: semantic.outline),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: semantic.outline,
        thickness: 1,
        space: 1,
      ),
      // The bar is a surface sitting on `background`, like the cards above it.
      // The selected pill is `secondaryContainer` — see the scheme comment for
      // why that role must stay pinned to the indigo container.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.secondaryContainer,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final base = AppTypography.textTheme.labelMedium!;
          return states.contains(WidgetState.selected)
              ? base.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                )
              : base.copyWith(color: semantic.onSurfaceMuted);
        }),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        modalBackgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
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
