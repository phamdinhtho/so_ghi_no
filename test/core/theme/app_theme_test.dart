import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_colors.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';

/// Guards the palette against a specific, silent failure mode: leaving a
/// `ColorScheme` role undefined.
///
/// `ColorScheme.light()`/`dark()` fill anything you omit with **their own
/// defaults**, which are the old Material baseline — teal. Nothing warns you.
/// The app shipped with a teal nav-bar pill because `secondaryContainer` was
/// never set, and `NavigationBar` paints its selected indicator with exactly
/// that role. It was only caught by looking at a screenshot.
void main() {
  /// Material's baseline defaults, i.e. "we forgot to define this".
  const materialTeal = Color(0xff03dac6);
  const materialTealDark = Color(0xff03dac5);

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    group(name, () {
      final scheme = theme.colorScheme;

      test('không role nào rơi về màu teal mặc định của Material', () {
        // Deliberately checks the *whole* secondary family, not just the one
        // role that bit us — the next omission will be a different role.
        final roles = <String, Color>{
          'primary': scheme.primary,
          'primaryContainer': scheme.primaryContainer,
          'secondary': scheme.secondary,
          'onSecondary': scheme.onSecondary,
          'secondaryContainer': scheme.secondaryContainer,
          'onSecondaryContainer': scheme.onSecondaryContainer,
          'surface': scheme.surface,
          'error': scheme.error,
          'outline': scheme.outline,
        };
        for (final entry in roles.entries) {
          expect(
            entry.value,
            isNot(anyOf(materialTeal, materialTealDark)),
            reason:
                '${entry.key} chưa được định nghĩa trong AppTheme.$name, nên '
                'Material đã điền màu teal mặc định của nó',
          );
        }
      });

      test(
        'pill của NavigationBar dùng màu trong palette, không phải teal',
        () {
          // This is the exact role NavigationBar paints its selected indicator
          // with. Pinned by name so the connection is not lost.
          expect(scheme.secondaryContainer, scheme.primaryContainer);
        },
      );

      test('brand primary KHÔNG phải xanh hay đỏ', () {
        // Green and red are data in this app (phải thu / phải trả). A green
        // primary button next to a green receivable amount destroys the meaning.
        final semantic = theme.extension<AppSemanticColors>()!;
        expect(scheme.primary, isNot(semantic.receivable));
        expect(scheme.primary, isNot(semantic.payable));
      });

      test('màu error KHÁC màu payable', () {
        // A failed form field must never read as "you owe money".
        final semantic = theme.extension<AppSemanticColors>()!;
        expect(scheme.error, isNot(semantic.payable));
      });

      test('AppSemanticColors có mặt trong extensions', () {
        // MoneyText reads this via a ThemeExtension; a theme missing it throws
        // at render time, not at compile time.
        expect(theme.extension<AppSemanticColors>(), isNotNull);
      });

      test('avatarPalette không lẫn với màu chiều nợ', () {
        // Avatar colours carry no meaning, so none of them may be mistakable
        // for a receivable/payable amount.
        final semantic = theme.extension<AppSemanticColors>()!;
        for (final color in avatarPalette) {
          expect(color, isNot(semantic.receivable));
          expect(color, isNot(semantic.payable));
        }
      });
    });
  }

  test('hai theme dùng tông KHÁC NHAU cho màu ngữ nghĩa', () {
    // Cố ý lệch tông: giá trị của theme sáng quá đậm để đọc trên nền tối, và
    // ngược lại. Gộp thành một giá trị cho mỗi vai là làm vỡ tương phản ở một
    // trong hai theme.
    final light = AppTheme.light.extension<AppSemanticColors>()!;
    final dark = AppTheme.dark.extension<AppSemanticColors>()!;

    expect(light.receivable, isNot(dark.receivable));
    expect(light.payable, isNot(dark.payable));
    expect(light.overdue, isNot(dark.overdue));
  });
}
