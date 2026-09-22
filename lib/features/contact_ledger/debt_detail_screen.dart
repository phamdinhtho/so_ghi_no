import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/context_ext.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_section_header.dart';
import '../../core/widgets/debt_status_badge.dart';
import '../../providers/app_providers.dart';
import '../../utils/date_format.dart';
import '../../utils/debt_calc.dart';
import '../debt_edit/debt_edit_screen.dart';
import '../interest_core/interest_breakdown.dart';
import '../payment_entry/payment_form_sheet.dart';
import '../reminder/reminder_slip_screen.dart';
import 'widgets/debt_amount_summary.dart';
import 'widgets/payment_row.dart';
import '../../core/theme/app_icons.dart';

/// One debt in full: principal, repaid, remaining, its dates, its note, its
/// status, and every payment made against it.
///
/// Takes a **`debtId`** for the same reason the ledger takes a `contactId` —
/// holding the object would freeze the figures at the moment it was opened,
/// which is exactly what `AC-OVW-02-08` forbids.
class DebtDetailScreen extends ConsumerStatefulWidget {
  const DebtDetailScreen({super.key, required this.debtId});

  final int debtId;

  @override
  ConsumerState<DebtDetailScreen> createState() => _DebtDetailScreenState();
}

class _DebtDetailScreenState extends ConsumerState<DebtDetailScreen> {
  bool _leaving = false;

  /// Leaves the screen when the debt — or its contact — no longer exists.
  ///
  /// As on the ledger screen, only `AsyncData(null)` means deleted.
  /// `AsyncLoading` and `AsyncError` must never be read as a deletion.
  void _leaveIfGone(AsyncValue<DebtDetailView?> value) {
    if (_leaving) return;
    if (value is! AsyncData<DebtDetailView?> || value.value != null) return;

    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(debtDetailProvider(widget.debtId));

    ref.listen<AsyncValue<DebtDetailView?>>(
      debtDetailProvider(widget.debtId),
      (previous, next) => _leaveIfGone(next),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết khoản nợ'),
        // The way into `BF-PAY-01`. In the app bar rather than in the list, so
        // it costs the body no vertical space — and it stays reachable on a
        // settled debt, because recording a forgotten instalment is legal
        // (`AF-02`); the sheet itself says the debt is already settled before
        // letting one through.
        actions: detail.valueOrNull == null
            ? null
            : [
                // The way into `BF-DEBT-02` (edit / delete). Specified as T13 of
                // `specs/debt_edit/` on 2026-08-22 and left "blocked" because
                // this screen did not exist yet — then never wired, so the whole
                // feature shipped in `1.0.0+2` marked ✅ with no way to reach
                // it. Same defect class as the invisible "Sửa đối tác" fixed in
                // `52af7ab`. Found 2026-09-05 while driving the app on an
                // emulator, not by any test — every unit was green.
                //
                // Only the id travels; the edit screen watches
                // `debtDetailProvider` itself, so nothing here waits on a
                // result — the figures re-derive on save or delete.
                IconButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DebtEditScreen(debtId: widget.debtId),
                    ),
                  ),
                  icon: const Icon(AppIcons.edit),
                  tooltip: 'Sửa khoản nợ',
                ),
                TextButton.icon(
                  onPressed: () => openPaymentFormSheet(context, widget.debtId),
                  icon: const Icon(AppIcons.add),
                  label: const Text('Ghi lần trả'),
                ),
              ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppEmptyState(
          icon: AppIcons.error,
          title: 'Không đọc được khoản nợ này',
          message: '$error',
        ),
        data: (view) {
          if (view == null) {
            _leaveIfGone(detail);
            return const AppEmptyState(
              icon: AppIcons.debt,
              title: 'Khoản nợ không còn trong sổ',
            );
          }

          final debt = view.debt;
          final dueDate = debt.dueDate;
          final note = debt.note;
          final payments = view.payments;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            children: [
              DebtAmountSummary(
                debt: debt,
                figures: view.figures,
                contactName: view.contact.name,
              ),
              // A debt with interest: gốc and lãi as two lines, and what settling it
              // costs today (`BF-DEBT-04` `BR-57`, `BR-69`). Nothing for one without.
              if (debt.interest != null) ...[
                const SizedBox(height: AppSpacing.lg),
                InterestBreakdown(
                  debt: debt,
                  balance: DebtCalc.interestOf(
                    debt,
                    payments,
                    ref.watch(currentDateProvider),
                  ),
                ),
              ],

              // The way into `BF-RMD-02`, deliberately in the body rather than
              // squeezed into the app bar beside "Ghi lần trả".
              //
              // Two reasons. It is a primary action on a debt someone still owes
              // — arguably *the* action, since knowing you are owed money was
              // never the hard part. And the last discoverability bug in this
              // project came from tucking a feature into a place nothing pointed
              // at (see `52af7ab`); a third item crowding an app bar is the same
              // mistake with extra steps.
              //
              // `canRemind` decides visibility, so `BR-25` and `EC-02` are
              // enforced by the button not existing: no reminder on a `borrow`
              // debt (the user is not the payee), and none on a settled or
              // overpaid one (there is nothing to ask for).
              if (canRemind(debt, view.figures)) ...[
                const SizedBox(height: AppSpacing.lg),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      ReminderSlipScreen.open(context, widget.debtId),
                  icon: const Icon(AppIcons.qr),
                  label: const Text('Nhắc nợ — tạo phiếu có mã QR'),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Overdue wins here exactly as it does on the list row:
                    // same figures, same badge, no second ranking.
                    _InfoRow(
                      label: 'Trạng thái',
                      value: DebtStatusBadge(
                        status: view.figures.status,
                        isOverdue: view.figures.isOverdue,
                        daysOverdue: view.figures.daysOverdue,
                        isDueSoon: view.figures.isDueSoon,
                        daysUntilDue: view.figures.daysUntilDue,
                      ),
                    ),
                    _InfoRow(
                      label: 'Đối tác',
                      value: Text(
                        view.contact.name,
                        style: context.text.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                    ),
                    _InfoRow(
                      label: 'Ngày phát sinh',
                      value: Text(
                        formatDisplayDate(debt.date),
                        style: context.text.bodyMedium,
                        textAlign: TextAlign.right,
                      ),
                    ),
                    // Having no deadline is a valid, common state (`BR-11`),
                    // so it is said out loud. A blank here would read as data
                    // that failed to load.
                    _InfoRow(
                      label: 'Hạn trả',
                      value: Text(
                        dueDate == null
                            ? 'Không có hạn'
                            : formatDisplayDate(dueDate),
                        style: context.text.bodyMedium,
                        textAlign: TextAlign.right,
                      ),
                    ),
                    if (note != null && note.trim().isNotEmpty)
                      _InfoRow(
                        label: 'Ghi chú',
                        value: Text(
                          note,
                          style: context.text.bodyMedium,
                          textAlign: TextAlign.right,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (payments.isEmpty)
                // The third empty state, and its own wording. "Chưa có khoản nợ
                // nào" pasted in here would say the debt itself had vanished.
                AppEmptyState(
                  icon: AppIcons.payment,
                  title: 'Chưa có lần trả nào',
                  message: 'Khoản này chưa được trả đồng nào.',
                  // "đầu tiên", not the same label as the app bar action: both
                  // are on screen at once here, and two identically-labelled
                  // buttons read as a rendering mistake.
                  actionLabel: 'Ghi lần trả đầu tiên',
                  onAction: () => openPaymentFormSheet(context, widget.debtId),
                )
              else ...[
                AppSectionHeader(
                  'Các lần trả · ${payments.length} lần',
                  // The list already supplies the horizontal gutter.
                  padding: const EdgeInsets.only(
                    top: AppSpacing.md,
                    bottom: AppSpacing.sm,
                  ),
                ),
                // Already ordered `date DESC` by the provider — the newest
                // payment is the one the user is checking on.
                for (final payment in payments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: PaymentRow(payment: payment),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceMuted,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: value),
          ),
        ],
      ),
    );
  }
}
