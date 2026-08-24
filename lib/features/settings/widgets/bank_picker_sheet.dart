import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../data/bank_directory.dart';
import '../../../core/theme/app_icons.dart';

/// Picks a bank from the bundled catalogue (`BF-SET-03` step 3).
///
/// A searchable list rather than a dropdown: `AF-01` requires that someone who
/// cannot find their bank be *told* it is not supported, and a dropdown of forty
/// rows offers no way to distinguish "not in the list" from "I scrolled past it".
class BankPickerSheet extends StatefulWidget {
  const BankPickerSheet({super.key});

  /// Returns the chosen bank, or `null` if the user backed out.
  static Future<Bank?> show(BuildContext context) => showModalBottomSheet<Bank>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const BankPickerSheet(),
  );

  @override
  State<BankPickerSheet> createState() => _BankPickerSheetState();
}

class _BankPickerSheetState extends State<BankPickerSheet> {
  final _controller = TextEditingController();
  List<Bank> _results = bankDirectory;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String query) => setState(() => _results = searchBanks(query));

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Text('Chọn ngân hàng', style: context.text.titleMedium),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _controller,
                  onChanged: _search,
                  autofocus: true,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(AppIcons.search),
                    labelText: 'Tìm theo tên hoặc mã',
                    hintText: 'Vietcombank, Ngoại thương, 970436…',
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _results.isEmpty
                // `AF-01` — says plainly that the app does not have this bank,
                // instead of leaving an empty list to read as a failed search.
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      children: [
                        Icon(
                          AppIcons.searchEmpty,
                          size: 40,
                          color: context.scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'App chưa hỗ trợ ngân hàng này',
                          style: context.text.titleSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Danh mục nằm trong app nên không tải thêm được. '
                          'Phiếu nhắc nợ vẫn tạo được, chỉ là không có mã QR.',
                          style: context.text.bodySmall?.copyWith(
                            color: context.scheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final bank = _results[index];
                      return ListTile(
                        title: Text(bank.shortName),
                        subtitle: Text(
                          bank.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => Navigator.pop(context, bank),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
