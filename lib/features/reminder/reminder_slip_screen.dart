import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_toast.dart';
import '../../providers/app_providers.dart';
import '../../utils/number_format.dart';
import 'slip_export.dart';
import 'widgets/reminder_slip_card.dart';
import '../../core/theme/app_icons.dart';

/// The preview gate of `BF-RMD-02` — step 3 of its main flow.
///
/// This screen exists so that nothing leaves the device before the user has
/// looked at it. The slip carries a real person's name, a real account number
/// and a figure they are about to ask someone for, and a sent message cannot be
/// recalled. That makes this the one place to stop.
///
/// It is also, deliberately, a **read-only** screen. Sharing a reminder is not a
/// bookkeeping event: it records no payment, changes no status, moves no due
/// date (`AC-RMD-02-07`). Ten reminders leave the ledger exactly as it was.
class ReminderSlipScreen extends ConsumerStatefulWidget {
  const ReminderSlipScreen({super.key, required this.debtId});

  final int debtId;

  static Future<void> open(BuildContext context, int debtId) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ReminderSlipScreen(debtId: debtId)),
  );

  @override
  ConsumerState<ReminderSlipScreen> createState() => _ReminderSlipScreenState();
}

class _ReminderSlipScreenState extends ConsumerState<ReminderSlipScreen> {
  /// Attached to the capture boundary. Only the slip sits inside it — the
  /// `AF-04` warning and everything else on this screen must stay out, or they
  /// would be shared along with it.
  final _boundaryKey = GlobalKey();

  bool _busy = false;
  bool _leaving = false;

  /// Leaves when the slip stops being valid underneath the user (`EC-09`).
  ///
  /// The provider returns `AsyncData(null)` once the debt is deleted, settled or
  /// overpaid — including by a payment recorded on the screen behind this one.
  /// Popping is the honest response: the alternative is a share button still
  /// offering a figure that has since been paid.
  void _leaveIfStale(AsyncValue<ReminderSlip?> value) {
    if (_leaving) return;
    if (value is! AsyncData<ReminderSlip?> || value.value != null) return;

    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppToast.success(context, 'Khoản nợ này không còn cần nhắc nữa.');
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.pop();
    });
  }

  Future<void> _share(ReminderSlip slip, SlipFormat format) async {
    // Guards against a second tap while the first capture is still encoding.
    // Two overlapping captures write the same temp path, and the loser shares a
    // half-written file.
    if (_busy) return;
    setState(() => _busy = true);

    try {
      final result = await shareSlip(
        boundaryKey: _boundaryKey,
        format: format,
        debtorName: slip.contact.name,
        debtId: slip.debt.id,
        shareText: _shareText(slip),
      );

      if (!mounted) return;
      switch (result.outcome) {
        // `EC-11` — backing out of the system sheet is a choice, not a failure,
        // so it gets no message at all. A toast here would read as a scolding.
        case SlipShareOutcome.cancelled:
          break;
        case SlipShareOutcome.shared:
          AppToast.success(context, 'Đã gửi phiếu nhắc nợ.');
        // `EC-10` — say where the file is rather than report a failure the user
        // can do nothing about.
        case SlipShareOutcome.noTarget:
          AppToast.error(
            context,
            'Không có ứng dụng nào nhận được phiếu. Đã lưu tại '
            '${result.path}',
          );
      }
    } catch (error) {
      // Rule 9 — an imperative action's failure is the UI's to catch.
      if (!mounted) return;
      AppToast.error(context, 'Không tạo được phiếu: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The message that travels beside the file.
  ///
  /// Short on purpose. The slip states the case; a long note turns a document
  /// into an argument, and the whole point of this feature is that the user does
  /// not have to compose the awkward sentence themselves.
  String _shareText(ReminderSlip slip) {
    final symbol = ref.read(currencySymbolProvider);
    final amount = formatMoney(slip.figures.remaining, currencySymbol: symbol);
    return 'Nhắc nợ: còn $amount. Quét mã QR trong phiếu để chuyển.';
  }

  @override
  Widget build(BuildContext context) {
    final slip = ref.watch(reminderSlipProvider(widget.debtId));

    ref.listen<AsyncValue<ReminderSlip?>>(
      reminderSlipProvider(widget.debtId),
      (previous, next) => _leaveIfStale(next),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Nhắc nợ')),
      body: slip.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppEmptyState(
          icon: AppIcons.error,
          title: 'Không dựng được phiếu nhắc nợ',
          message: '$error',
        ),
        data: (view) {
          if (view == null) {
            _leaveIfStale(slip);
            return const AppEmptyState(
              icon: AppIcons.success,
              title: 'Khoản nợ này không còn cần nhắc',
            );
          }
          return _Preview(view: view, boundaryKey: _boundaryKey);
        },
      ),
      bottomNavigationBar: slip.valueOrNull == null
          ? null
          : _ShareBar(
              busy: _busy,
              onShare: (format) => _share(slip.requireValue!, format),
            ),
    );
  }
}

/// The scrollable body: warnings first, then the slip inside its capture
/// boundary.
class _Preview extends StatelessWidget {
  const _Preview({required this.view, required this.boundaryKey});

  final ReminderSlip view;
  final GlobalKey boundaryKey;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenH),
      child: Column(
        children: [
          if (view.alsoOwedToContact > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: _TwoWayNotice(amount: view.alsoOwedToContact),
            ),
          if (view.qrPayload == null)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.lg),
              child: _NoAccountNotice(),
            ),

          // Everything above is for the sender's eyes. Only what is inside this
          // boundary becomes the image, which is why the notices sit outside it
          // — `BR-27` limits the slip to one debt and one contact, and a warning
          // about the user's own finances is neither.
          RepaintBoundary(
            key: boundaryKey,
            child: ReminderSlipCard(
              slip: view,
              currencySymbol: ProviderScope.containerOf(
                context,
              ).read(currencySymbolProvider),
              showInterestDecimals: ProviderScope.containerOf(
                context,
              ).read(showInterestDecimalsProvider),
              // Null for a debt without interest, which then prints as before.
              interest: ProviderScope.containerOf(
                context,
              ).read(interestBalanceProvider(view.debt.id)),
            ),
          ),
        ],
      ),
    );
  }
}

/// `AF-04` — this contact is owed money too.
///
/// Shown to the user, never printed on the slip. The figures are not netted
/// (`BR-21`); this only makes sure nobody sends a demand for a million while
/// forgetting they owe five hundred thousand back.
class _TwoWayNotice extends ConsumerWidget {
  const _TwoWayNotice({required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbol = ref.watch(currencySymbolProvider);
    final scheme = context.scheme;

    return _Notice(
      icon: AppIcons.swap,
      // `scheme.error` is a distinct tone from the red used for "phải trả", so
      // this reads as a heads-up rather than as a debt figure.
      color: scheme.error,
      child: Text(
        'Bạn cũng đang nợ người này '
        '${formatMoney(amount, currencySymbol: symbol)}. '
        'Phiếu không trừ khoản đó.',
        style: context.text.bodySmall,
      ),
    );
  }
}

/// `AF-02` — no payee account, so no QR. Not a blocker.
class _NoAccountNotice extends StatelessWidget {
  const _NoAccountNotice();

  @override
  Widget build(BuildContext context) {
    return _Notice(
      icon: AppIcons.qr,
      color: context.scheme.onSurfaceVariant,
      child: Text(
        'Chưa khai tài khoản nhận tiền, nên phiếu chưa có mã QR. Vào Cài đặt '
        'để khai — phiếu này vẫn gửi được.',
        style: context.text.bodySmall,
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.child});

  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// The two ways out: an image, or a PDF (`AF-03`).
///
/// The image is the filled button because chat apps preview it inline — the
/// recipient reads the slip without choosing to open an attachment from someone
/// asking them for money. The PDF is the quieter option for printing or for
/// keeping (`AF-01`).
class _ShareBar extends StatelessWidget {
  const _ShareBar({required this.busy, required this.onShare});

  final bool busy;
  final void Function(SlipFormat format) onShare;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.all(AppSpacing.screenH),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: busy ? null : () => onShare(SlipFormat.png),
              icon: busy
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(AppIcons.share),
              label: const Text('Chia sẻ ảnh'),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton(
            onPressed: busy ? null : () => onShare(SlipFormat.pdf),
            child: const Text('PDF'),
          ),
        ],
      ),
    );
  }
}
