import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/features/contacts/widgets/delete_contact_dialog.dart';

import '../../support/money_chars.dart';

/// The highest-stakes dialog in the app: it is the last thing between the user
/// and irreversible data loss with no backup anywhere (`BR-09`, `BR-23`).
///
/// Amount assertions use `findRichText: true` because the figures are rendered
/// as `TextSpan`s inside a sentence — plain `find.text` matches only whole
/// `Text` widgets and silently finds nothing here.
void main() {
  Future<void> pump(
    WidgetTester tester, {
    required int debtCount,
    required int receivable,
    required int payable,
    bool dark = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: Scaffold(
          body: DeleteContactDialog(
            contactName: 'Nguyễn Văn A',
            debtCount: debtCount,
            receivable: receivable,
            payable: payable,
          ),
        ),
      ),
    );
  }

  group('không có khoản nợ nào', () {
    testWidgets('không hứa mất gì, không có cảnh báo hoàn tác', (tester) async {
      await pump(tester, debtCount: 0, receivable: 0, payable: 0);

      expect(find.text('Xoá Nguyễn Văn A?'), findsOneWidget);
      expect(find.text('Đối tác này chưa có khoản nợ nào.'), findsOneWidget);
      // Không mất dữ liệu nợ nào thì không cần cảnh báo nặng.
      expect(find.text('Không thể hoàn tác.'), findsNothing);
    });
  });

  group('một chiều', () {
    testWidgets('chỉ phải thu — nêu đúng số khoản và số tiền', (tester) async {
      await pump(tester, debtCount: 3, receivable: 1000000, payable: 0);

      expect(find.text('Xoá Nguyễn Văn A và 3 khoản nợ?'), findsOneWidget);
      expect(find.textContaining('Nguyễn Văn A đang nợ bạn'), findsOneWidget);
      expect(
        find.textContaining(money('1.000.000'), findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('Bạn đang nợ'), findsNothing);
      expect(find.text('Không thể hoàn tác.'), findsOneWidget);
    });

    testWidgets('chỉ phải trả — đảo đúng chiều câu chữ', (tester) async {
      await pump(tester, debtCount: 2, receivable: 0, payable: 400000);

      expect(find.textContaining('Bạn đang nợ Nguyễn Văn A'), findsOneWidget);
      expect(find.textContaining('đang nợ bạn'), findsNothing);
      expect(
        find.textContaining(money('400.000'), findRichText: true),
        findsOneWidget,
      );
    });
  });

  group('hai chiều — case dễ làm sai nhất', () {
    testWidgets(
      'số dư bù trừ bằng 0 vẫn phải nêu CẢ HAI con số (AC-CT-01-05)',
      (tester) async {
        // Nếu dialog này netting hai chiều lại, nó sẽ hiện "0 đ" và nói với
        // người dùng rằng họ không mất gì — trong khi thực tế đang mất hai
        // khoản 5 triệu còn sống. Đó là lý do BR-21 nói số dư chỉ để hiển thị,
        // không phải để tất toán.
        await pump(tester, debtCount: 2, receivable: 5000000, payable: 5000000);

        expect(
          find.textContaining(money('5.000.000'), findRichText: true),
          findsNWidgets(2),
        );
        expect(find.textContaining('đang nợ bạn'), findsOneWidget);
        expect(find.textContaining('Bạn đang nợ'), findsOneWidget);
        expect(
          find.textContaining('số dư bù trừ không có nghĩa là không mất gì'),
          findsOneWidget,
        );
      },
    );

    testWidgets('hai chiều lệch nhau — nêu đúng hai số khác nhau', (
      tester,
    ) async {
      await pump(tester, debtCount: 4, receivable: 1000000, payable: 400000);

      expect(
        find.textContaining(money('1.000.000'), findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining(money('400.000'), findRichText: true),
        findsOneWidget,
      );
      // Không được hiện số dư ròng 600.000 ở đây — nó che mất quy mô thật.
      expect(
        find.textContaining(money('600.000'), findRichText: true),
        findsNothing,
      );
    });
  });

  group('mọi khoản đã tất toán', () {
    testWidgets('nói rõ đang mất LỊCH SỬ, không nói mất tiền', (tester) async {
      // Số dư 0 nhưng vẫn có 3 khoản bị xoá. Đây là bằng chứng "tôi đã trả
      // rồi" — giá trị chính của app này — nên câu chữ phải khác hẳn trường
      // hợp chưa có khoản nợ nào.
      await pump(tester, debtCount: 3, receivable: 0, payable: 0);

      expect(find.text('Xoá Nguyễn Văn A và 3 khoản nợ?'), findsOneWidget);
      expect(find.textContaining('đã tất toán sẽ mất theo'), findsOneWidget);
      expect(find.text('Đối tác này chưa có khoản nợ nào.'), findsNothing);
      expect(find.text('Không thể hoàn tác.'), findsOneWidget);
    });
  });

  group('hành động', () {
    testWidgets('Huỷ trả về false, Xoá trả về true', (tester) async {
      final results = <bool?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  results.add(
                    await DeleteContactDialog.show(
                      context,
                      contactName: 'A',
                      debtCount: 1,
                      receivable: 1000,
                      payable: 0,
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();
      expect(results, [false]);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xoá'));
      await tester.pumpAndSettle();
      expect(results, [false, true]);
    });

    testWidgets('bỏ qua dialog (barrier) coi như huỷ, không xoá', (
      tester,
    ) async {
      // `show` trả `false` khi dialog bị đóng mà không chọn gì — mặc định phải
      // là "không xoá", không bao giờ là null lọt xuống thành xoá.
      final results = <bool?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  results.add(
                    await DeleteContactDialog.show(
                      context,
                      contactName: 'A',
                      debtCount: 0,
                      receivable: 0,
                      payable: 0,
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      // Chạm ra ngoài dialog.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(results, [false]);
    });
  });

  testWidgets('render được ở giao diện tối', (tester) async {
    await pump(
      tester,
      debtCount: 2,
      receivable: 1000000,
      payable: 400000,
      dark: true,
    );
    expect(tester.takeException(), isNull);
  });
}
