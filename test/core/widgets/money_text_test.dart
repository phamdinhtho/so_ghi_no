import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/core/widgets/money_text.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

/// Chuỗi mong đợi dựng qua các helper ở `test/support/money_chars.dart` thay vì
/// viết ký tự thật. Non-breaking space và dấu trừ toán học trông y hệt khoảng
/// trắng và hyphen trong editor, nên viết thẳng chúng vào đây tạo ra một test
/// fail mà diff trông như đang so hai chuỗi giống nhau — đã xảy ra một lần khi
/// viết file này.
void main() {
  /// Overrides only `currencySymbolProvider`: MoneyText is a ConsumerWidget
  /// solely to read the symbol, so this keeps the test off sqflite entirely.
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool dark = false,
    String symbol = 'đ',
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [currencySymbolProvider.overrideWithValue(symbol)],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(body: Center(child: child)),
        ),
      ),
    );
  }

  group('chiều nợ không bao giờ chỉ dựa vào màu', () {
    testWidgets('lend hiện dấu +', (tester) async {
      await pump(
        tester,
        const MoneyText(amount: 1250000, direction: DebtDirection.lend),
      );
      expect(find.text(plusMoney('1.250.000')), findsOneWidget);
    });

    testWidgets('borrow hiện dấu trừ dù số tiền lưu là số dương', (tester) async {
      // Chiều nằm ở `direction`, không ở dấu của số tiền (BR-03) — widget phải
      // tự suy ra dấu hiển thị từ chiều.
      await pump(
        tester,
        const MoneyText(amount: 1250000, direction: DebtDirection.borrow),
      );
      expect(find.text(minusMoney('1.250.000')), findsOneWidget);
    });

    testWidgets('showLabel thêm nhãn chữ — mã hoá thứ ba', (tester) async {
      await pump(
        tester,
        const MoneyText(
          amount: 500000,
          direction: DebtDirection.borrow,
          showLabel: true,
        ),
      );
      expect(find.text('phải trả'), findsOneWidget);
    });

    testWidgets('màu lend và borrow khác nhau', (tester) async {
      await pump(
        tester,
        const Column(
          children: [
            MoneyText(amount: 1000, direction: DebtDirection.lend),
            MoneyText(amount: 1000, direction: DebtDirection.borrow),
          ],
        ),
      );
      final colors = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.style?.color)
          .toList();
      expect(colors[0], isNot(colors[1]));
    });
  });

  group('số tiền ÂM kèm direction — khoản trả dư', () {
    // Hồi quy cho một bug thật: phiên bản đầu làm `amount.abs()` rồi suy dấu
    // thuần từ `direction`, nên số còn lại âm của một khoản cho vay trả dư
    // render thành "+200.000 đ, phải thu" — ngược hoàn toàn, và bằng màu xanh.
    // Trả dư một khoản người ta nợ mình nghĩa là giờ MÌNH nợ lại họ.
    testWidgets('lend + số âm -> dấu trừ, không phải dấu cộng', (tester) async {
      await pump(
        tester,
        const MoneyText(amount: -200000, direction: DebtDirection.lend),
      );
      expect(find.text(minusMoney('200.000')), findsOneWidget);
      expect(find.text(plusMoney('200.000')), findsNothing);
    });

    testWidgets('lend + số âm -> màu PHẢI TRẢ, không phải phải thu', (
      tester,
    ) async {
      await pump(
        tester,
        const Column(
          children: [
            MoneyText(amount: -200000, direction: DebtDirection.lend),
            MoneyText(amount: 200000, direction: DebtDirection.borrow),
          ],
        ),
      );
      final colors = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.style?.color)
          .toList();
      // Cùng một sự thật ("mình đang nợ 200k") nên phải cùng một màu.
      expect(colors[0], colors[1]);
    });

    testWidgets('borrow + số âm -> dấu cộng (họ nợ lại mình)', (tester) async {
      await pump(
        tester,
        const MoneyText(amount: -200000, direction: DebtDirection.borrow),
      );
      expect(find.text(plusMoney('200.000')), findsOneWidget);
    });

    testWidgets('semantics theo dấu HIỆU DỤNG, không theo direction thô', (
      tester,
    ) async {
      await pump(
        tester,
        const MoneyText(amount: -200000, direction: DebtDirection.lend),
      );
      final text = tester.widget<Text>(find.byType(Text));
      expect(text.semanticsLabel, contains('phải trả'));
      expect(text.semanticsLabel, isNot(contains('phải thu')));
    });

    testWidgets('nhãn chữ cũng theo dấu hiệu dụng', (tester) async {
      await pump(
        tester,
        const MoneyText(
          amount: -200000,
          direction: DebtDirection.lend,
          showLabel: true,
        ),
      );
      expect(find.text('phải trả'), findsOneWidget);
      expect(find.text('phải thu'), findsNothing);
    });
  });

  group('signed — số dư đã bù trừ', () {
    testWidgets('số dư dương là phải thu', (tester) async {
      await pump(tester, const MoneyText(amount: 600000, signed: true));
      expect(find.text(plusMoney('600.000')), findsOneWidget);
    });

    testWidgets('số dư âm là phải trả', (tester) async {
      await pump(tester, const MoneyText(amount: -600000, signed: true));
      expect(find.text(minusMoney('600.000')), findsOneWidget);
    });

    testWidgets('số dư 0 không có dấu', (tester) async {
      await pump(tester, const MoneyText(amount: 0, signed: true));
      expect(find.text(money('0')), findsOneWidget);
    });
  });

  testWidgets('dùng cả direction và signed là lỗi lập trình', (tester) async {
    // Hai cách mã hoá chiều cùng lúc sẽ mâu thuẫn khi số dư âm, nên assert chặn
    // ngay ở constructor thay vì để nó hiển thị sai.
    expect(
      () => MoneyText(
        amount: 1000,
        direction: DebtDirection.lend,
        signed: true,
      ),
      throwsAssertionError,
    );
  });

  testWidgets('số tiền dài không tràn dòng', (tester) async {
    await pump(
      tester,
      const SizedBox(
        width: 80,
        child: MoneyText(amount: 123456789012, direction: DebtDirection.lend),
      ),
    );
    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.byType(Text));
    expect(text.overflow, TextOverflow.ellipsis);
    expect(text.maxLines, 1);
  });

  testWidgets('semantics nêu cả số tiền và chiều', (tester) async {
    await pump(
      tester,
      const MoneyText(amount: 1000, direction: DebtDirection.borrow),
    );
    final text = tester.widget<Text>(find.byType(Text));
    expect(text.semanticsLabel, contains('phải trả'));
  });

  group('chiều nợ + ký hiệu tiền tệ khác', () {
    // Khoảng trống còn lại sau khi `MoneyText` thành `ConsumerWidget`: các ca
    // đổi ký hiệu chỉ phủ số không dấu và `signed:`, chưa phủ nhánh
    // `direction:` — tức đúng nhánh suy dấu từ chiều nợ.
    testWidgets('lend giữ dấu + và nhãn phải thu với ký hiệu mới', (
      tester,
    ) async {
      await pump(
        tester,
        const MoneyText(
          amount: 1250000,
          direction: DebtDirection.lend,
          showLabel: true,
        ),
        symbol: r'$',
      );

      expect(find.text(plusMoney('1.250.000', symbol: r'$')), findsOneWidget);
      expect(find.text('phải thu'), findsOneWidget);
    });

    testWidgets('borrow giữ dấu trừ và nhãn phải trả với ký hiệu mới', (
      tester,
    ) async {
      await pump(
        tester,
        const MoneyText(
          amount: 1250000,
          direction: DebtDirection.borrow,
          showLabel: true,
        ),
        symbol: '€',
      );

      expect(find.text(minusMoney('1.250.000', symbol: '€')), findsOneWidget);
      expect(find.text('phải trả'), findsOneWidget);
    });

    testWidgets('khoản trả dư vẫn đảo đúng dấu với ký hiệu mới', (
      tester,
    ) async {
      await pump(
        tester,
        const MoneyText(amount: -200000, direction: DebtDirection.lend),
        symbol: '¥',
      );

      expect(find.text(minusMoney('200.000', symbol: '¥')), findsOneWidget);
      expect(find.text(plusMoney('200.000', symbol: '¥')), findsNothing);
    });
  });

  testWidgets('render được ở cả giao diện tối', (tester) async {
    await pump(
      tester,
      const MoneyText(amount: 1000, direction: DebtDirection.lend),
      dark: true,
    );
    expect(tester.takeException(), isNull);
    expect(find.text(plusMoney('1.000')), findsOneWidget);
  });
}
