import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/context_ext.dart';
import '../theme/app_icons.dart';

/// Transient success/error feedback.
///
/// **`Overlay`-based, not `ScaffoldMessenger`.** Most failures in this app
/// surface from inside a dialog or bottom sheet — saving a debt, confirming a
/// delete — and a `ScaffoldMessenger` snackbar renders *behind* those, so the
/// user sees nothing at all and assumes the action worked. An overlay entry sits
/// above them.
///
/// Not for field validation: a bad amount belongs **inline** next to the input,
/// where the user is looking, not in a toast that disappears.
abstract final class AppToast {
  static void success(BuildContext context, String message) =>
      _show(context, message, isError: false);

  static void error(BuildContext context, String message) =>
      _show(context, message, isError: true);

  static void _show(
    BuildContext context,
    String message, {
    required bool isError,
  }) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    final entry = OverlayEntry(
      builder: (context) => _ToastBody(message: message, isError: isError),
    );
    overlay.insert(entry);

    // Errors stay longer than confirmations: the user has to read and act on
    // them, not just notice them.
    Future.delayed(Duration(milliseconds: isError ? 4000 : 2200), () {
      if (entry.mounted) entry.remove();
    });
  }
}

class _ToastBody extends StatelessWidget {
  const _ToastBody({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    return Positioned(
      left: AppSpacing.lg,
      right: AppSpacing.lg,
      bottom: MediaQuery.of(context).padding.bottom + AppSpacing.xl,
      child: SafeArea(
        child: Material(
          elevation: 6,
          shadowColor: scheme.shadow,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          color: isError ? scheme.error : scheme.inverseSurface,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(
                  isError ? AppIcons.error : AppIcons.success,
                  size: 20,
                  color: isError ? scheme.onError : scheme.onInverseSurface,
                  semanticLabel: isError ? 'Lỗi' : 'Thành công',
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    message,
                    style: context.text.bodyLarge?.copyWith(
                      color: isError ? scheme.onError : scheme.onInverseSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
