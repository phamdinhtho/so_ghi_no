import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../data/bank_directory.dart';
import '../../../data/models/app_settings.dart';
import '../../../providers/app_providers.dart';
import '../../../utils/number_format.dart';
import '../../../utils/vietqr.dart';
import 'payee_account_sheet.dart';
import '../../../core/theme/app_icons.dart';

/// Shows the user's receiving account, and — the part that matters — the actual
/// QR code built from it (`BF-SET-03`, `AC-SET-03-02`).
///
/// ## The preview is a verification step, not decoration
///
/// A wrong digit in an account number is invisible: every slip still generates,
/// every code still scans, the money simply never arrives. And the bank BIN
/// beneath it cannot be checked by anything inside this repo at all — see the
/// warning at the top of `bank_directory.dart`.
///
/// Rendering the real code here, with an instruction to scan it once with the
/// user's own banking app, is the only verification that exists for either. That
/// app resolves the BIN and shows which bank and which account holder it found.
/// Getting it wrong then costs nothing; getting it wrong after telling somebody
/// to pay costs the payment.
class PayeeAccountSection extends ConsumerWidget {
  const PayeeAccountSection({super.key, required this.settings});

  /// Amount encoded in the preview code.
  ///
  /// A real figure rather than zero, because the payload refuses non-positive
  /// amounts for good reason (`BR-15`) and because a bank app needs something
  /// plausible to show a confirmation screen for. Labelled as a test amount so
  /// nobody thinks the app has decided they are owed ten thousand đồng.
  static const int previewAmount = 10000;

  final AppSettings settings;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    // Rule 10 — names what is lost and what is not. The second half matters
    // more than the first: people hesitate to delete anything in a ledger app
    // in case it takes a debt with it.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xoá tài khoản nhận tiền?'),
        content: const Text(
          'Phiếu nhắc nợ sẽ không còn mã QR cho tới khi bạn khai lại.\n\n'
          'Không khoản nợ nào bị ảnh hưởng. Các phiếu đã gửi cho người khác '
          'thì không thu hồi được.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      // `AF-03`. `PayeeAccount.toRows` writes empty rows for a null account, so
      // this really clears the keys — omitting them would leave the old value in
      // the table and the account would be back on the next launch.
      await ref
          .read(settingsProvider.notifier)
          .save(settings.copyWith(payee: null));
      if (!context.mounted) return;
      AppToast.success(context, 'Đã xoá tài khoản nhận tiền.');
    } catch (error) {
      if (!context.mounted) return;
      AppToast.error(context, 'Không xoá được: $error');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payee = settings.payee;

    if (payee == null) {
      return ListTile(
        leading: const Icon(AppIcons.bank),
        title: const Text('Chưa khai tài khoản nhận tiền'),
        subtitle: const Text(
          'Khai một lần để phiếu nhắc nợ có mã QR, người nợ quét là chuyển '
          'được.',
        ),
        trailing: const Icon(AppIcons.chevronRight),
        onTap: () => PayeeAccountSheet.show(context, settings),
      );
    }

    final bank = bankForBin(payee.bankBin);
    String? payload;
    try {
      payload = buildVietQrPayload(
        bankBin: payee.bankBin,
        accountNumber: payee.accountNumber,
        amount: previewAmount,
        description: 'Kiem tra tai khoan',
      );
    } on VietQrError {
      // A stored account the builder rejects — a BIN from a catalogue that has
      // since changed, say. Showing the details without a code beats taking the
      // settings screen down over it.
      payload = null;
    }

    return Column(
      children: [
        ListTile(
          leading: const Icon(AppIcons.bank),
          title: Text(bank?.shortName ?? 'Ngân hàng ${payee.bankBin}'),
          subtitle: Text(
            payee.holderName.isEmpty
                ? payee.accountNumber
                : '${payee.accountNumber}\n${payee.holderName}',
          ),
          isThreeLine: payee.holderName.isNotEmpty,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => PayeeAccountSheet.show(context, settings),
                icon: const Icon(AppIcons.edit),
                tooltip: 'Sửa tài khoản',
              ),
              IconButton(
                onPressed: () => _delete(context, ref),
                icon: const Icon(AppIcons.delete),
                tooltip: 'Xoá tài khoản',
              ),
            ],
          ),
        ),
        if (payload != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenH,
              0,
              AppSpacing.screenH,
              AppSpacing.lg,
            ),
            child: _ScanCheck(payload: payload),
          ),
      ],
    );
  }
}

/// The one-time scan check. See the class doc above for why this is not optional.
class _ScanCheck extends ConsumerWidget {
  const _ScanCheck({required this.payload});

  final String payload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbol = ref.watch(currencySymbolProvider);
    final amount = formatMoney(
      PayeeAccountSection.previewAmount,
      currencySymbol: symbol,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Light plate under the code regardless of the app's theme: a scanner
          // reads contrast, and a QR on a dark surface is a QR that does not
          // scan. Pinned through a Theme rather than a literal white, so
          // `core/theme` stays the only place with `Color` values — the same
          // approach the slip card takes, for the same reason.
          Theme(
            data: AppTheme.light,
            child: Builder(
              builder: (context) => Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: QrImageView(
                  data: payload,
                  size: 96,
                  padding: EdgeInsets.zero,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  eyeStyle: QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  dataModuleStyle: QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quét thử một lần', style: context.text.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Mở app ngân hàng của bạn và quét mã này. Nó phải hiện đúng '
                  'ngân hàng và đúng tên chủ tài khoản của bạn. Sai thì sửa lại '
                  'ở trên.',
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Mã thử · $amount · không cần bấm chuyển',
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
