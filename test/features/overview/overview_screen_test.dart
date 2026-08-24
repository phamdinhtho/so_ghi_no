import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/core/widgets/app_empty_state.dart';
import 'package:so_ghi_no/core/widgets/money_text.dart';
import 'package:so_ghi_no/features/overview/overview_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

void main() {
  /// Overrides the summary directly. The screen's job is turning figures into
  /// wording, so feeding it figures tests exactly that and nothing else —
  /// `ledger_summary_test.dart` already covers how the figures are produced.
  Future<void> pump(
    WidgetTester tester, {
    required int receivable,
    required int payable,
    required int overdueCount,
    required int debtCount,
    // Defaults to zero so every existing case keeps asserting what it always
    // did: with nothing due soon the card does not render at all (`AF-01`).
    int dueSoonCount = 0,
    bool dark = false,
  }) async {
    final summary = AsyncData<LedgerSummary>((
      receivable: receivable,
      payable: payable,
      net: receivable - payable,
      overdueCount: overdueCount,
      dueSoonCount: dueSoonCount,
      debtCount: debtCount,
    ));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [ledgerSummaryProvider.overrideWithValue(summary)],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const OverviewScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('bốn trạng thái, bốn câu chữ KHÁC NHAU', () {
    // Ba trong bốn trạng thái này đều có thể hiện 0 đ. Dùng chung câu chữ giữa
    // chúng là nói với người dùng có hai khoản 5 triệu còn sống rằng họ không
    // còn nợ gì.

    testWidgets('sổ trống — mời ghi khoản đầu tiên, KHÔNG hiện 0 đ', (
      tester,
    ) async {
      await pump(
        tester,
        receivable: 0,
        payable: 0,
        overdueCount: 0,
        debtCount: 0,
      );

      expect(find.text('Sổ của bạn đang trống'), findsOneWidget);
      expect(find.text('Ghi khoản nợ đầu tiên'), findsOneWidget);
      // Nút đó phải mở form ghi nợ, không phải chuyển tab. Một nút ghi "ghi
      // khoản nợ" mà đưa tới danh sách người là một lời hứa app không giữ.
      expect(
        tester.widget<AppEmptyState>(find.byType(AppEmptyState)).onAction,
        isNotNull,
      );
      // "0 đ" ở đây đọc như một số dư thật, trong khi sự thật là "chưa bắt đầu".
      expect(find.text(money('0')), findsNothing);
      expect(find.byType(MoneyText), findsNothing);
    });

    testWidgets(
      'mọi khoản đã tất toán — khác hẳn sổ trống, có đường vào lịch sử',
      (tester) async {
        await pump(
          tester,
          receivable: 0,
          payable: 0,
          overdueCount: 0,
          debtCount: 3,
        );

        expect(find.text('Mọi khoản nợ đã tất toán'), findsOneWidget);
        expect(find.textContaining('3 khoản nợ đã tất toán'), findsOneWidget);
        expect(find.text('Xem lịch sử sổ nợ'), findsOneWidget);
        // Không được rơi vào câu chữ của sổ trống.
        expect(find.text('Sổ của bạn đang trống'), findsNothing);
        expect(find.byType(AppEmptyState), findsNothing);
      },
    );

    testWidgets('bù trừ vừa khít — nói rõ là bù trừ, không phải sạch nợ', (
      tester,
    ) async {
      await pump(
        tester,
        receivable: 5000000,
        payable: 5000000,
        overdueCount: 0,
        debtCount: 2,
      );

      expect(find.text('Hai chiều đang bù trừ vừa khít'), findsOneWidget);
      expect(find.text('Mọi khoản nợ đã tất toán'), findsNothing);
      expect(find.text('Sổ của bạn đang trống'), findsNothing);
      // Hai tổng thành phần vẫn phải hiện để thấy quy mô thật đằng sau số 0.
      expect(
        find.text(plusMoney('5.000.000')),
        findsOneWidget,
        reason: 'thẻ phải thu',
      );
      expect(
        find.text(minusMoney('5.000.000')),
        findsOneWidget,
        reason: 'thẻ phải trả',
      );
    });

    testWidgets('trường hợp thường — nêu chiều bằng chữ', (tester) async {
      await pump(
        tester,
        receivable: 3000000,
        payable: 1000000,
        overdueCount: 0,
        debtCount: 4,
      );

      expect(find.text('Bạn đang được nợ'), findsOneWidget);
      expect(find.text(plusMoney('2.000.000')), findsOneWidget);
    });

    testWidgets('trường hợp thường, chiều ngược lại', (tester) async {
      await pump(
        tester,
        receivable: 1000000,
        payable: 3000000,
        overdueCount: 0,
        debtCount: 4,
      );

      expect(find.text('Bạn đang nợ'), findsOneWidget);
      expect(find.text(minusMoney('2.000.000')), findsOneWidget);
    });
  });

  group('hai thẻ tổng', () {
    testWidgets('màu KHỚP nhãn — phải trả không được xanh như phải thu', (
      tester,
    ) async {
      // Hồi quy cho bug thật: `_SubtotalCard` từng truyền `direction: null`, nên
      // màu suy từ dấu của một con số luôn dương → cả hai thẻ đều xanh, và màu
      // nói ngược lại cái nhãn ngay phía trên.
      await pump(
        tester,
        receivable: 3000000,
        payable: 1000000,
        overdueCount: 0,
        debtCount: 2,
      );

      final receivableColor = tester
          .widget<Text>(find.text(plusMoney('3.000.000')))
          .style
          ?.color;
      final payableColor = tester
          .widget<Text>(find.text(minusMoney('1.000.000')))
          .style
          ?.color;

      expect(receivableColor, isNotNull);
      expect(payableColor, isNot(receivableColor));
    });

    testWidgets('tổng bằng 0 KHÔNG bị ẩn (AF-01)', (tester) async {
      // Ẩn một tổng bằng 0 nghĩa là lần đầu nó xuất hiện, người dùng tưởng lỗi.
      await pump(
        tester,
        receivable: 1000000,
        payable: 0,
        overdueCount: 0,
        debtCount: 1,
      );

      expect(find.text('Phải thu'), findsOneWidget);
      expect(find.text('Phải trả'), findsOneWidget);
    });
  });

  group('quá hạn', () {
    testWidgets('không có khoản quá hạn = TIN TỐT, không phải danh sách rỗng', (
      tester,
    ) async {
      await pump(
        tester,
        receivable: 1000000,
        payable: 0,
        overdueCount: 0,
        debtCount: 1,
      );

      expect(find.text('Không có khoản nào quá hạn'), findsOneWidget);
      // Một placeholder "chưa có dữ liệu" ở đây đọc như mất dữ liệu.
      expect(find.byType(AppEmptyState), findsNothing);
    });

    testWidgets('có khoản quá hạn thì nêu số lượng', (tester) async {
      await pump(
        tester,
        receivable: 1000000,
        payable: 0,
        overdueCount: 2,
        debtCount: 3,
      );

      expect(find.text('2 khoản đã quá hạn'), findsOneWidget);
    });
  });

  testWidgets('đúng MỘT số cỡ display trên màn hình', (tester) async {
    // Sáu con số cùng cỡ chữ thì người dùng không đọc con nào.
    await pump(
      tester,
      receivable: 3000000,
      payable: 1000000,
      overdueCount: 1,
      debtCount: 4,
    );

    final displays = tester
        .widgetList<MoneyText>(find.byType(MoneyText))
        .where((w) => w.size == MoneySize.display);
    expect(displays, hasLength(1));
  });

  testWidgets('đang tải hiện spinner, KHÔNG hiện sổ trống', (tester) async {
    // `?? true` từng biến "chưa tải xong" thành "rỗng", nên một sổ có dữ liệu
    // có thể nháy qua màn hình lần-đầu-dùng.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerSummaryProvider.overrideWithValue(
            const AsyncLoading<LedgerSummary>(),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const OverviewScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Sổ của bạn đang trống'), findsNothing);
  });

  testWidgets('render được ở giao diện tối', (tester) async {
    await pump(
      tester,
      receivable: 3000000,
      payable: 1000000,
      overdueCount: 1,
      debtCount: 4,
      dark: true,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Bạn đang được nợ'), findsOneWidget);
  });
}
