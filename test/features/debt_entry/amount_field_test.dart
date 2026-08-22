import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/currency.dart';
import 'package:so_ghi_no/features/debt_entry/widgets/amount_field.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

/// `AmountField` is the input side of the currency setting, and it was the half
/// that got missed: `MoneyText` read `currencySymbolProvider` while this field
/// hardcoded `đ`. Switching currency then relabelled every *rendered* amount and
/// left all three amount **inputs** saying `đ` — a `BR-04` violation sitting in
/// the one place the user is actually typing a number.
void main() {
  Future<void> pump(
    WidgetTester tester, {
    required String symbol,
    TextEditingController? controller,
    bool dark = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currencySymbolProvider.overrideWithValue(symbol)],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: AmountField(
              controller: controller ?? TextEditingController(),
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('hậu tố theo cài đặt, không hardcode đ', (tester) async {
    for (final currency in Currency.values) {
      await pump(tester, symbol: currency.symbol);

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(
        field.decoration?.suffixText,
        currency.symbol,
        reason: currency.code,
      );
    }
  });

  testWidgets('vẫn chặn được dấu trừ và dấu chấm (BR-02)', (tester) async {
    // `digitsOnly` chạy trước mọi formatter khác, nên "số tiền âm" không phải
    // giá trị người dùng gõ ra được — không phải chuyện validate sau khi gõ.
    final controller = TextEditingController();
    await pump(tester, symbol: r'$', controller: controller);

    await tester.enterText(find.byType(TextField), '-1.250,50');

    // `125.050`, not `125050`: digitsOnly strips everything non-numeric, then
    // the grouping formatter puts its own separators back. What matters is that
    // the minus and the decimal comma are gone — the dots that remain are the
    // field's own thousands separators.
    expect(controller.text, '125.050');
    expect(controller.text, isNot(contains('-')));
    expect(controller.text, isNot(contains(',')));
  });

  testWidgets('nhóm nghìn ngay lúc gõ, độc lập với ký hiệu', (tester) async {
    final controller = TextEditingController();
    await pump(tester, symbol: '€', controller: controller);

    await tester.enterText(find.byType(TextField), '1250000');
    expect(controller.text, '1.250.000');
  });

  testWidgets('render được ở giao diện tối', (tester) async {
    await pump(tester, symbol: '¥', dark: true);
    expect(tester.takeException(), isNull);
  });
}
