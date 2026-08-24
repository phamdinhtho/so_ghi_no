import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../data/bank_directory.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/payee_account.dart';
import '../../../providers/app_providers.dart';
import 'bank_picker_sheet.dart';

/// The form behind `BF-SET-03`: which bank, which account, whose name.
///
/// Three fields and one job — make sure the number that ends up in a QR code is
/// the number the user meant. Everything unusual in here serves that:
/// separators are stripped as they type (`EC-01`), letters are allowed because
/// some banks issue them (`EC-02`), and the bank cannot be left unset because
/// without it there is no code to build (`EC-03`).
class PayeeAccountSheet extends ConsumerStatefulWidget {
  const PayeeAccountSheet({super.key, required this.settings});

  final AppSettings settings;

  static Future<void> show(BuildContext context, AppSettings settings) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => PayeeAccountSheet(settings: settings),
      );

  @override
  ConsumerState<PayeeAccountSheet> createState() => _PayeeAccountSheetState();
}

class _PayeeAccountSheetState extends ConsumerState<PayeeAccountSheet> {
  late final TextEditingController _account;
  late final TextEditingController _holder;
  Bank? _bank;
  bool _saving = false;
  String? _bankError;

  @override
  void initState() {
    super.initState();
    // `AF-02` of `BF-SET-03` — editing prefills, and saving replaces the one
    // account rather than adding a second.
    final existing = widget.settings.payee;
    _account = TextEditingController(text: existing?.accountNumber ?? '');
    _holder = TextEditingController(text: existing?.holderName ?? '');
    _bank = bankForBin(existing?.bankBin);
  }

  @override
  void dispose() {
    _account.dispose();
    _holder.dispose();
    super.dispose();
  }

  Future<void> _pickBank() async {
    final chosen = await BankPickerSheet.show(context);
    if (chosen == null) return;
    setState(() {
      _bank = chosen;
      _bankError = null;
    });
  }

  Future<void> _save() async {
    final bank = _bank;
    if (bank == null) {
      // `EC-03` — and the message says *why*, because "bắt buộc" alone does not
      // explain what the bank is for.
      setState(() => _bankError = 'Thiếu ngân hàng thì không sinh được mã QR');
      return;
    }

    final account = _account.text.trim();
    if (account.isEmpty) {
      AppToast.error(context, 'Chưa nhập số tài khoản');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref
          .read(settingsProvider.notifier)
          .save(
            widget.settings.copyWith(
              payee: PayeeAccount(
                bankBin: bank.bin,
                accountNumber: account,
                holderName: _holder.text.trim(),
              ),
            ),
          );
      if (!mounted) return;
      Navigator.pop(context);
      // The preview the user is sent back to is the point of `AC-SET-03-02`:
      // the settings section below renders the finished QR, so closing this
      // sheet *is* seeing what the debtor will see.
      AppToast.success(context, 'Đã lưu. Quét thử mã bên dưới để kiểm tra.');
    } catch (error) {
      // Rule 9 — imperative notifier calls do not route errors into AsyncValue.
      if (!mounted) return;
      AppToast.error(context, 'Không lưu được: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bank = _bank;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        // Lifts the sheet above the keyboard, which otherwise covers the save
        // button on exactly the field people need to check most closely.
        bottom: AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.settings.payee == null
                  ? 'Khai tài khoản nhận tiền'
                  : 'Sửa tài khoản nhận tiền',
              style: context.text.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Đây là tài khoản của BẠN — nơi người nợ chuyển tiền về.',
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            InputDecorator(
              decoration: InputDecoration(
                labelText: 'Ngân hàng',
                errorText: _bankError,
                border: const OutlineInputBorder(),
              ),
              child: InkWell(
                onTap: _pickBank,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        bank?.shortName ?? 'Chọn ngân hàng',
                        style: bank == null
                            ? context.text.bodyLarge?.copyWith(
                                color: context.scheme.onSurfaceVariant,
                              )
                            : context.text.bodyLarge,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _account,
              // `EC-01` — separators never reach the field, so what the user sees
              // is already the cleaned value. People paste "1234 5678 90" out of
              // a banking app constantly, and the payload rejects anything that
              // is not a letter or a digit.
              //
              // A formatter rather than rewriting the controller from inside
              // `onChanged`, which is what the first version did and what an
              // emulator caught within a minute: typing "1023 4567-890" left the
              // field holding "1023". Assigning `controller.value` while the
              // framework is still delivering that same edit re-enters the edit
              // pipeline, and the remaining input is dropped. A formatter runs
              // *as part of* the edit instead of after it, so there is nothing to
              // race.
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9A-Za-z]')),
              ],
              // Not `TextInputType.number`: `EC-02` allows letters, and a
              // numeric keyboard would leave those users unable to type their
              // own account number.
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Số tài khoản',
                helperText: 'Dán được — dấu cách và gạch sẽ tự bỏ',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _holder,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Chủ tài khoản',
                // `EC-04` — nobody is asked to type without diacritics. Folding
                // for the QR happens where the QR is built.
                helperText: 'Ghi có dấu bình thường',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Huỷ'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Lưu'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
