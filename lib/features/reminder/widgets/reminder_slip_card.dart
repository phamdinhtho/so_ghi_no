import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_providers.dart';
import '../../../utils/date_format.dart';
import '../../../utils/debt_calc.dart' show InterestBalance;
import '../../../utils/number_format.dart';

/// The reminder slip itself — the thing that becomes a PNG and gets sent to
/// someone else (`BF-RMD-02`).
///
/// ## Why this is not styled like the rest of the app
///
/// Every other widget here follows the viewer's theme. This one is pinned to
/// [AppTheme.light], always, because it is a **document rather than a screen**.
/// It is captured to a flat image and handed to a stranger's chat app: nobody
/// exports the reader's dark mode along with it, a dark slip in a light chat
/// thread reads as a rendering fault, and printing one costs a page of toner
/// (`AF-01` allows printing).
///
/// Pinning it through a [Theme] rather than by writing colours here keeps the
/// project rule intact — `core/theme` stays the only place with `Color` literals.
///
/// ## Fixed width
///
/// [slipWidth] is fixed rather than filling the screen. The capture happens at a
/// known logical size so the PNG has a known pixel size on every phone; letting
/// it size to the viewport would make the image bigger or smaller depending on
/// whose phone made it, and would reflow the layout at the same time.
class ReminderSlipCard extends StatelessWidget {
  const ReminderSlipCard({
    super.key,
    required this.slip,
    this.currencySymbol = 'đ',
    this.interest,
    this.showInterestDecimals = false,
  });

  /// Logical width of the slip. At a capture ratio of 3 this yields a 1 080 px
  /// wide image — enough to read on a phone and to print small, without being a
  /// file people wait for on mobile data.
  static const double slipWidth = 360;

  final ReminderSlip slip;
  final String currencySymbol;

  /// The Cài đặt switch (`BR-62`): print the interest split with 4 decimals, or —
  /// the default — in whole đồng. A parameter, not a provider read, for the same
  /// reason as [currencySymbol]: this widget is rendered offscreen to an image.
  final bool showInterestDecimals;

  /// The exact gốc / lãi split, for a debt **with interest** (`BF-DEBT-04`
  /// `REQ-11.2`, `BR-57`). `null` for one without — the slip is then exactly what
  /// it always was.
  ///
  /// The person reading the slip has a right to know how much of what they are
  /// asked for is principal and how much is interest, so the two are printed as
  /// separate lines and never merged. The **total** above them and the QR are the
  /// rounded whole-đồng amount: a bank transfer cannot carry 0,4322 đồng.
  final InterestBalance? interest;

  String _money(int amount) =>
      formatMoney(amount, currencySymbol: currencySymbol);

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: Builder(
        // A Builder so the descendants read the *pinned* theme rather than the
        // one from above this widget. Without it, `Theme.of(context)` here would
        // still be the app's, and the slip would follow dark mode after all.
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          final text = Theme.of(context).textTheme;

          return Container(
            width: slipWidth,
            color: scheme.surface,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PHIẾU NHẮC NỢ',
                  style: text.labelSmall?.copyWith(
                    letterSpacing: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  slip.contact.name,
                  style: text.titleLarge,
                  maxLines: 2,
                  // `EC-06` — a long name is cut. The figures below never are.
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Còn phải trả',
                  style: text.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                // On its own line, not beside its label. The same fix as the
                // ledger header: at display size the figure is what does not
                // fit, so sharing a row with anything guarantees a truncation
                // that no test sees.
                Text(_money(slip.figures.remaining), style: text.displaySmall),

                const SizedBox(height: AppSpacing.lg),
                _Row(label: 'Gốc khoản nợ', value: _money(slip.debt.principal)),
                if (interest case final split?) ...[
                  _Row(
                    label: 'Gốc còn lại',
                    value: formatVanShown(
                      split.principal,
                      decimals: showInterestDecimals,
                      currencySymbol: currencySymbol,
                    ),
                  ),
                  _Row(
                    label: 'Lãi tích luỹ',
                    value: formatVanShown(
                      split.interest,
                      decimals: showInterestDecimals,
                      currencySymbol: currencySymbol,
                    ),
                  ),
                ],
                // `EC-01` — printed whenever anything has been repaid, because a
                // slip asking for 400k against a 1tr debt looks like a mistake
                // unless it also shows where the other 600k went.
                if (slip.figures.paid > 0)
                  _Row(label: 'Đã trả', value: _money(slip.figures.paid)),
                _Row(
                  label: 'Ngày vay',
                  value: formatDisplayDate(slip.debt.date),
                ),
                // `EC-05` — no due date means no line at all. Printing "không
                // có hạn" invites the reader to treat the absence as a term.
                if (slip.debt.dueDate case final due?)
                  _Row(
                    label: 'Hạn trả',
                    value: slip.figures.isOverdue
                        ? '${formatDisplayDate(due)} · quá hạn '
                              '${slip.figures.daysOverdue} ngày'
                        : formatDisplayDate(due),
                  ),

                const SizedBox(height: AppSpacing.lg),
                Divider(color: scheme.outlineVariant, height: 1),
                const SizedBox(height: AppSpacing.lg),

                if (slip.qrPayload case final payload?)
                  _TransferBlock(
                    payload: payload,
                    slip: slip,
                    amountText: _money(slip.figures.remaining),
                  )
                else
                  // `AF-02`. Addressed to the person holding the phone, not to
                  // the debtor — they are the only one who can fix it, and the
                  // slip is still perfectly usable without it.
                  Text(
                    'Chưa khai tài khoản nhận tiền, nên phiếu này không có mã '
                    'QR. Khai ở Cài đặt để lần sau có.',
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The QR code and — just as important — the same values in words beside it.
///
/// `BR-26`: a QR code is the one thing on this slip that nobody can check by
/// looking. If it is wrong, or the reader's camera will not focus, the text is
/// what turns a failed scan into a manual transfer instead of a lost payment.
class _TransferBlock extends StatelessWidget {
  const _TransferBlock({
    required this.payload,
    required this.slip,
    required this.amountText,
  });

  final String payload;
  final ReminderSlip slip;
  final String amountText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final payee = slip.payee!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            QrImageView(
              data: payload,
              size: 116,
              padding: EdgeInsets.zero,
              // Explicit black on white, taken from the pinned light scheme
              // rather than left to the default: a scanner reads contrast, and
              // a QR tinted to match a brand is a QR that fails in poor light.
              backgroundColor: scheme.surface,
              eyeStyle: QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: scheme.onSurface,
              ),
              dataModuleStyle: QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slip.bank?.shortName ?? 'Ngân hàng ${payee.bankBin}',
                    style: text.titleSmall,
                  ),
                  Text(payee.accountNumber, style: text.bodyMedium),
                  if (payee.holderName.isNotEmpty)
                    Text(
                      payee.holderName.toUpperCase(),
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'ND: ${slip.purpose}',
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Quét mã để chuyển $amountText',
          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// One label/value line of the slip's detail block.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Both sides flex, and they fail differently on purpose: the label may
          // be **truncated** (a shortened "Gốc khoản …" still reads), the value
          // may only **wrap** (a truncated "1.000.0…" is a different number, and
          // "quá hạn 9 ngà…" is a different claim).
          //
          // The first version left the value un-flexed, reasoning that a child
          // with no flex cannot be shortened. It cannot — it *overflows*: a
          // non-flex child in a Row is handed `maxWidth: infinity`, so it never
          // wraps and never ellipsizes, it just runs off the edge. That is the
          // same trap this project hit on the ledger header in v1.0, made a
          // second time here, and caught only because a test rendered the long
          // "hạn trả · quá hạn N ngày" value.
          Expanded(
            flex: 2,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: text.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
