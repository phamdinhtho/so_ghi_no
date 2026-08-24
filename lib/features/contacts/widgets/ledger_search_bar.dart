import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../providers/app_providers.dart';
import '../../../core/theme/app_icons.dart';

/// Search box and the filter chips, at the top of Sổ nợ (`BF-OVW-03`).
///
/// A `StatefulWidget` for one reason: the [TextEditingController]. The query
/// itself lives in a provider so the list can be derived from it, but the
/// controller has to be owned by a widget that disposes it — and it also has to
/// follow the provider back when something else clears it (`AF-04`, and the
/// filter arriving preset from Tổng quan).
class LedgerSearchBar extends ConsumerStatefulWidget {
  const LedgerSearchBar({super.key});

  @override
  ConsumerState<LedgerSearchBar> createState() => _LedgerSearchBarState();
}

class _LedgerSearchBarState extends ConsumerState<LedgerSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    // Seeded from the provider rather than empty: this widget can be rebuilt
    // from scratch (tab switch, rotation) while a query is still in effect, and
    // an empty box over a filtered list is the same lie `BR-35` is about.
    _controller = TextEditingController(text: ref.read(ledgerSearchProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(ledgerSearchProvider);
    final filter = ref.watch(ledgerFilterProvider);

    // Keeps the box in step when the query is cleared from somewhere else —
    // `AF-04`'s single action, or arriving here from Tổng quan. Guarded so
    // typing is never interrupted by its own echo.
    if (_controller.text != query) {
      _controller.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.sm,
        AppSpacing.screenH,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            onChanged: (value) =>
                ref.read(ledgerSearchProvider.notifier).state = value,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(AppIcons.search),
              hintText: 'Tìm theo tên hoặc số điện thoại',
              isDense: true,
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () =>
                          ref.read(ledgerSearchProvider.notifier).state = '',
                      icon: const Icon(AppIcons.clear),
                      tooltip: 'Xoá từ khoá',
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final option in LedgerFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: FilterChip(
                      label: Text(_labelOf(option)),
                      selected: filter == option,
                      // Re-tapping the active chip returns to `tất cả`, so the
                      // way out of a filter is the same control that got you
                      // into it.
                      onSelected: (selected) =>
                          ref.read(ledgerFilterProvider.notifier).state =
                              selected ? option : LedgerFilter.all,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _labelOf(LedgerFilter filter) => switch (filter) {
    LedgerFilter.all => 'Tất cả',
    LedgerFilter.receivable => 'Phải thu',
    LedgerFilter.payable => 'Phải trả',
    LedgerFilter.dueSoon => 'Sắp tới hạn',
    LedgerFilter.overdue => 'Quá hạn',
  };
}

/// "Đang xem 3 trên 40" — `AC-OVW-03-10`.
///
/// Shown only while something is actually narrowing the list, so it is
/// information rather than noise. It exists because a short list gives no hint
/// that a longer one is behind it, and the user's conclusion from that is "my
/// data is gone", not "a filter is on".
class LedgerCountLine extends StatelessWidget {
  const LedgerCountLine({
    super.key,
    required this.showing,
    required this.total,
    required this.onClear,
  });

  final int showing;
  final int total;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.sm,
        AppSpacing.sm,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Đang xem $showing trên $total',
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(onPressed: onClear, child: const Text('Xem tất cả')),
        ],
      ),
    );
  }
}
