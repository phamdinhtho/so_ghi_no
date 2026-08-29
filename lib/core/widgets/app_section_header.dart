import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/context_ext.dart';

/// The label over a group of rows or cards — "Cần chú ý", "Đơn vị tiền",
/// "Còn nợ · 3 khoản".
///
/// One widget because three screens had each grown their own: Tổng quan's
/// `_SectionLabel` was muted and inset 4px, Cài đặt's `_SectionHeader` was
/// indigo and inset a full gutter, and Sổ nợ's section rows were a third thing
/// again. Nobody chose those differences; they are just what three separate
/// private classes drift into.
///
/// Unlike the same header in `so_cham_cong`, the label is **not** uppercased.
/// That app's labels are short English-shaped words; these are Vietnamese and
/// carry diacritics, which uppercase flattens into a row of near-identical tall
/// shapes ("ĐƠN VỊ TIỀN") — and several of these labels also carry a live count,
/// which is data and should not be shouted.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader(
    this.label, {
    super.key,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.screenH,
      AppSpacing.page,
      AppSpacing.screenH,
      AppSpacing.sm,
    ),
  });

  final String label;

  /// A group-level action ("Xem tất cả"), so a section doesn't need a
  /// full-width button just to offer one.
  final Widget? trailing;

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.text.labelSmall?.copyWith(
                color: context.colors.onSurfaceMuted,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
