import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/features/all_settle/settle_confirm_dialog.dart';

import '../../support/money_chars.dart';

/// `BF-PAY-02` — what the confirmation says before any payment is written.
///
/// The figures matter more here than anywhere else in the feature: this is the
/// last screen between a tap and N rows in the `payments` table, and there is no
/// undo for the group.
void main() {
  /// `ProviderScope` + the real theme are both mandatory: `MoneyText` reads
  /// `currencySymbolProvider` and pulls `AppSemanticColors` off a
  /// `ThemeExtension`.
  Future<void> pumpDialog(
    WidgetTester tester, {
    required int debtCount,
    required int receivable,
    required int payable,
    String paymentDate = '2026-09-01',
  }) {
    return tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SettleConfirmDialog(
              debtCount: debtCount,
              receivable: receivable,
              payable: payable,
              paymentDate: paymentDate,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('nêu đúng số khoản sắp tất toán', (tester) async {
    await pumpDialog(tester, debtCount: 3, receivable: 500000, payable: 0);

    expect(find.text('Tất toán 3 khoản?'), findsOneWidget);
  });

  testWidgets('một chiều: chỉ hiện figure có số, không in "0 đ"', (
    tester,
  ) async {
    await pumpDialog(tester, debtCount: 2, receivable: 500000, payable: 0);

    expect(find.text('Thu về'), findsOneWidget);
    expect(find.text(plusMoney('500.000')), findsOneWidget);
    // Dòng "Trả đi 0 đ" trong một hộp xác nhận đọc như một lỗi, và dạy người
    // dùng bấm qua mà không đọc — cùng lý do `DeleteDebtDialog` không bao giờ
    // in "0 lần trả".
    expect(find.text('Trả đi'), findsNothing);
    expect(find.text(money('0')), findsNothing);
  });

  testWidgets('chiều ngược lại: chỉ hiện "Trả đi"', (tester) async {
    await pumpDialog(tester, debtCount: 1, receivable: 0, payable: 800000);

    expect(find.text('Trả đi'), findsOneWidget);
    expect(find.text(minusMoney('800.000')), findsOneWidget);
    expect(find.text('Thu về'), findsNothing);
  });

  testWidgets('hai chiều bù nhau: vẫn hiện CẢ HAI số, không phải net 0', (
    tester,
  ) async {
    // Đây là lý do dialog không dùng một số net. Net của lựa chọn này bằng 0,
    // và "tổng 0 đ" mô tả sai hoàn toàn việc sắp xảy ra: 2 payment sắp được
    // ghi, tổng cộng 600.000 đồng đổi chủ (`BR-21`).
    await pumpDialog(tester, debtCount: 2, receivable: 300000, payable: 300000);

    expect(find.text('Tất toán 2 khoản?'), findsOneWidget);
    expect(find.text(plusMoney('300.000')), findsOneWidget);
    expect(find.text(minusMoney('300.000')), findsOneWidget);
  });

  testWidgets('nói rõ ngày trả và việc không hoàn tác được cả nhóm', (
    tester,
  ) async {
    await pumpDialog(
      tester,
      debtCount: 2,
      receivable: 500000,
      payable: 0,
      paymentDate: '2026-09-01',
    );

    expect(
      find.textContaining('bằng đúng số còn lại, ngày 01/09/2026'),
      findsOneWidget,
    );
    expect(find.textContaining('Không hoàn tác được cả nhóm'), findsOneWidget);
  });

  testWidgets('chiều nợ không chỉ nằm ở màu — có cả dấu và nhãn (Rule 4)', (
    tester,
  ) async {
    await pumpDialog(tester, debtCount: 2, receivable: 300000, payable: 300000);

    // `showLabel: true` trên mỗi figure: hai số cùng độ lớn, ngược chiều, chỉ
    // phân biệt bằng màu thì người mù màu mất sạch thông tin.
    expect(find.text('phải thu'), findsOneWidget);
    expect(find.text('phải trả'), findsOneWidget);
  });

  group('showSettleConfirmDialog — giá trị trả về', () {
    /// Mở dialog từ một nút, để có `Navigator` thật cho `pop` chạy qua.
    Future<bool?> openAndTap(WidgetTester tester, String label) async {
      bool? result;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    result = await showSettleConfirmDialog(
                      context,
                      debtCount: 2,
                      receivable: 500000,
                      payable: 0,
                      paymentDate: '2026-09-01',
                    );
                  },
                  child: const Text('mở'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('mở'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('"Tất toán" -> true', (tester) async {
      expect(await openAndTap(tester, 'Tất toán'), isTrue);
    });

    testWidgets('"Huỷ" -> false, không ghi gì (REQ-4)', (tester) async {
      expect(await openAndTap(tester, 'Huỷ'), isFalse);
    });
  });
}
