import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A contact's initial in a coloured circle.
///
/// The colour comes from `avatarPalette` and means **nothing** — it only helps
/// tell one person from another in a list. That palette deliberately avoids the
/// receivable/payable hues so an avatar can never be misread as a debt
/// direction.
class ContactAvatar extends StatelessWidget {
  const ContactAvatar({
    super.key,
    required this.name,
    required this.colorIndex,
    this.size = 40,
  });

  final String name;
  final int colorIndex;
  final double size;

  /// First letter of the trimmed name, uppercased.
  ///
  /// Falls back to `?` rather than throwing: the name is guaranteed non-empty at
  /// the repository boundary, but a widget crashing an entire list over one odd
  /// row is a worse failure than one odd-looking avatar.
  String get _initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    // Modulo rather than an assert: a colorIndex from a future build with a
    // bigger palette must still render, not crash.
    final color = avatarPalette[colorIndex.abs() % avatarPalette.length];

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      // The contact's name is already announced by the row this sits in;
      // repeating the initial would just add noise for a screen reader.
      child: ExcludeSemantics(
        child: Text(
          _initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
