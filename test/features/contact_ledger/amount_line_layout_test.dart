import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/core/widgets/money_text.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/features/contact_ledger/widgets/debt_amount_summary.dart';
import 'package:so_ghi_no/features/payment_entry/widgets/debt_balance_header.dart';
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// Regression for a defect only a screenshot showed: the *Còn lại* figure — the
/// whole point of the debt-detail screen — rendered as `+1.000.00…` while half
/// the row sat empty.
///
/// Cause: `Expanded(label)` + `Flexible(amount)` in a `Row`. Both carry flex 1,
/// so the short word "Còn lại" claimed half the width and the number was
/// squeezed into what was left.
///
/// **These are structural assertions, not geometric ones, and that is
/// deliberate.** The first attempt measured `RenderParagraph.didExceedMaxLines`
/// — which failed for the wrong reason: widget tests render with a test font
/// whose every glyph is a full em square, so `+1.000.000 đ` measures 12 × 32px
/// there and truncates at widths where the real font fits comfortably. A
/// geometric assertion in a widget test is measuring the test font, not the app.
/// So this pins the flex configuration that caused the bug, and the visual
/// result is verified on a device.
void main() {
  Debt debt({
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
  }) => Debt(
    id: 1,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    createdAt: 0,
  );

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currencySymbolProvider.overrideWithValue('đ')],
        child: MaterialApp(
          theme: AppTheme.light,
          // Wide enough that the test font cannot overflow: this suite is about
          // which child is flexed, and an overflow from font metrics would mask
          // that with noise.
          home: Scaffold(body: SizedBox(width: 1400, child: child)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The label must take its **intrinsic** width, not a flex share.
  void expectLabelNotFlexed(WidgetTester tester, String label) {
    expect(
      find.ancestor(of: find.text(label), matching: find.byType(Expanded)),
      findsNothing,
      reason:
          'nhãn "$label" đang được flex — nó sẽ chiếm một phần chiều rộng theo '
          'tỉ lệ thay vì theo nội dung, và bóp số tiền vào phần còn lại',
    );
    expect(
      find.ancestor(of: find.text(label), matching: find.byType(Flexible)),
      findsNothing,
      reason: 'nhãn "$label" đang được flex (Flexible)',
    );
  }

  /// The amount must be flexed, so its constraint is finite and `MoneyText`'s
  /// `maxLines: 1` + `ellipsis` can engage as a last resort.
  void expectAmountFlexed(WidgetTester tester, Finder amount) {
    expect(
      find.ancestor(of: amount, matching: find.byType(Expanded)),
      findsWidgets,
      reason:
          'số tiền không được flex — child không flex trong Row nhận '
          'maxWidth: infinity, nên ellipsis không bao giờ kích hoạt và số dài '
          'sẽ tràn khỏi dòng',
    );
  }

  group('DebtAmountSummary', () {
    testWidgets('nhãn Gốc / Đã trả không chiếm phần chiều rộng theo tỉ lệ', (
      tester,
    ) async {
      final d = debt();
      await pump(
        tester,
        DebtAmountSummary(
          debt: d,
          figures: DebtCalc.figures(d, const [], DateTime(2026, 8, 22)),
          contactName: 'Anh Ba',
        ),
      );

      expectLabelNotFlexed(tester, 'Gốc');
      expectLabelNotFlexed(tester, 'Đã trả');
      expectAmountFlexed(tester, find.byType(MoneyText).first);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Còn lại nằm trên DÒNG RIÊNG, không cạnh nhãn', (tester) async {
      // Ở `MoneySize.display` (32px) con số này không vừa cạnh một nhãn ở bề
      // rộng điện thoại — đổi child nào được flex cũng không cứu được, vì thứ
      // không vừa là cỡ chữ. Nên nó được xếp dọc, như số dư ròng ở Tổng quan.
      final d = debt();
      await pump(
        tester,
        DebtAmountSummary(
          debt: d,
          figures: DebtCalc.figures(d, const [], DateTime(2026, 8, 22)),
          contactName: 'Anh Ba',
        ),
      );

      final headline = find.byWidgetPredicate(
        (w) => w is MoneyText && w.size == MoneySize.display,
      );
      expect(headline, findsOneWidget);
      // Nếu nó lại bị đặt cạnh nhãn thì cả hai sẽ có cùng một Row tổ tiên.
      expect(
        find.ancestor(of: find.text('Còn lại'), matching: find.byType(Row)),
        findsNothing,
        reason:
            'nhãn "Còn lại" lại nằm trong một Row — nó phải đứng riêng dòng',
      );
    });

    testWidgets('khoản TRẢ DƯ vẫn giữ đúng cấu trúc', (tester) async {
      final d = debt(principal: 1000000);
      const payments = [
        Payment(
          id: 1,
          debtId: 1,
          amount: 1200000,
          date: '2026-08-10',
          createdAt: 0,
        ),
      ];
      await pump(
        tester,
        DebtAmountSummary(
          debt: d,
          figures: DebtCalc.figures(d, payments, DateTime(2026, 8, 22)),
          contactName: 'Anh Ba',
        ),
      );

      expectLabelNotFlexed(tester, 'Gốc');
      expect(find.text('Đã trả dư'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('DebtBalanceHeader', () {
    testWidgets('cùng bug, cùng phải sửa', (tester) async {
      final d = debt(principal: 9876543210);
      final figures = DebtCalc.figures(d, const [], DateTime(2026, 8, 22));
      await pump(
        tester,
        DebtBalanceHeader(
          principal: d.principal,
          paid: figures.paid,
          remaining: figures.remaining,
          overpaidBy: DebtCalc.overpayBy(d, const [], 0),
          direction: d.direction,
          status: figures.status,
        ),
      );

      expectLabelNotFlexed(tester, 'Gốc');
      expectLabelNotFlexed(tester, 'Đã trả');
      expectLabelNotFlexed(tester, 'Còn lại');
      expectAmountFlexed(tester, find.byType(MoneyText).first);
      expect(tester.takeException(), isNull);
    });
  });
}
