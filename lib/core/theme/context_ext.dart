import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Shorthands so a widget never reaches for a literal colour.
extension AppThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);

  ColorScheme get scheme => Theme.of(this).colorScheme;

  TextTheme get text => Theme.of(this).textTheme;

  /// The debt-direction / status colours. See [AppSemanticColors].
  AppSemanticColors get colors =>
      Theme.of(this).extension<AppSemanticColors>()!;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
