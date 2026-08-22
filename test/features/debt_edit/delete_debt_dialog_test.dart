import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/features/debt_edit/widgets/delete_debt_dialog.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

/// The last thing between the user and losing a debt **plus every payment they
/// logged against it**, with no undo (`AC-DEBT-02-06`, `EC-05`, Rule 10).
///
/// Every amount expectation is built from `money()` — `formatMoney` emits U+00A0
/// before `đ`, which is indistinguishable from a space in an editor, so a
/// hand-typed literal fails with a diff that looks like two identical strings.
///
/// `ProviderScope` is mandatory here even though the dialog itself reads no
/// data: it renders `MoneyText`, which is a `ConsumerWidget`. Only
/// `currencySymbolProvider` is overridden, which keeps the test off sqflite
/// entirely.
void main() {
  const lend = Debt(
    id: 7,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-01',
    createdAt: 0,
  );

  const borrow = Debt(
    id: 8,
    contactId: 1,
    direction: DebtDirection.borrow,
    principal: 1000000,
    date: '2026-08-01',
    createdAt: 0,
  );

  Future<void> pump(
    WidgetTester tester, {
    Debt debt = lend,
    required int paymentCount,
    required int paidTotal,
    bool thenReenter = false,
    bool dark = false,
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [currencySymbolProvider.overrideWithValue('đ')],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: DeleteDebtDialog(
              debt: debt,
              contactName: 'Anh Tuấn',
              paymentCount: paymentCount,
              paidTotal: paidTotal,
              thenReenter: thenReenter,
            ),
          ),
        ),
      ),
    );
  }

  group('có lần trả — AC-DEBT-02-06', () {
    testWidgets('nêu ĐÚNG số lần trả sẽ mất và tổng tiền đã trả', (
      tester,
    ) async {
      await pump(tester, paymentCount: 4, paidTotal: 800000);

      // Con số thật, không phải "các lần trả": người dùng không nhớ mình đã ghi
      // bao nhiêu lần, và đó là phần công sức lớn nhất họ đang mất (`EC-05`).
      expect(find.text('Xoá khoản nợ và 4 lần trả?'), findsOneWidget);
      expect(find.textContaining('4 lần trả đã ghi'), findsOneWidget);
      expect(find.textContaining(money('800.000')), findsOneWidget);
      expect(find.text('Không thể hoàn tác.'), findsOneWidget);
    });

    testWidgets('nêu số gốc kèm chiều nợ, không chỉ bằng màu (Rule 4)', (
      tester,
    ) async {
      await pump(tester, paymentCount: 4, paidTotal: 800000);

      // MoneyText: dấu + cho khoản phải thu. Không có nó thì hộp thoại không nói
      // được nó đang xoá khoản nào.
      expect(find.text(plusMoney('1.000.000')), findsOneWidget);
      expect(find.textContaining('Anh Tuấn'), findsOneWidget);
    });

    testWidgets('khoản phải trả đảo dấu, cùng một số gốc dương (BR-03)', (
      tester,
    ) async {
      await pump(tester, debt: borrow, paymentCount: 1, paidTotal: 200000);

      expect(find.text(minusMoney('1.000.000')), findsOneWidget);
      expect(find.text('Xoá khoản nợ và 1 lần trả?'), findsOneWidget);
    });

    testWidgets('một lần trả 0 đồng vẫn là một lần trả sẽ mất', (tester) async {
      // paidTotal == 0 với paymentCount > 0 là hợp lệ về mặt hiển thị: số lần
      // trả là cái người dùng mất, không phải số tiền.
      await pump(tester, paymentCount: 2, paidTotal: 0);

      expect(find.text('Xoá khoản nợ và 2 lần trả?'), findsOneWidget);
      // Cả câu, không phải `textContaining(money('0'))`: mọi số tiền kết thúc
      // bằng `0`+nbsp+`đ` nên chuỗi đó cũng khớp `+1.000.000 đ` ở dòng gốc.
      expect(
        find.text('2 lần trả đã ghi sẽ mất theo — tổng ${money('0')}.'),
        findsOneWidget,
      );
    });
  });

  group('chưa có lần trả nào — REQ-6.1', () {
    testWidgets('câu chữ riêng, và KHÔNG BAO GIỜ in "0 lần trả"', (
      tester,
    ) async {
      await pump(tester, paymentCount: 0, paidTotal: 0);

      expect(find.text('Xoá khoản nợ này?'), findsOneWidget);
      expect(find.text('Khoản này chưa có lần trả nào.'), findsOneWidget);
      // Một con số 0 trong lời cảnh báo đọc như lỗi và dạy người dùng bỏ qua
      // hộp thoại.
      expect(find.textContaining('0 lần trả'), findsNothing);
      expect(find.textContaining('lần trả đã ghi'), findsNothing);
      // Vẫn phải nói rõ là không hoàn tác được: khoản nợ vẫn mất.
      expect(find.text('Không thể hoàn tác.'), findsOneWidget);
    });
  });

  group('AF-02 — xoá để ghi lại đúng chiều', () {
    testWidgets('nói rõ form ghi nợ sẽ mở sau khi xoá', (tester) async {
      await pump(tester, paymentCount: 3, paidTotal: 500000, thenReenter: true);

      // Vẫn phải nêu 3 lần trả: "sửa chiều nợ" nghe không có vẻ phá huỷ gì.
      expect(find.text('Xoá khoản nợ và 3 lần trả?'), findsOneWidget);
      expect(find.textContaining('ghi lại đúng chiều'), findsOneWidget);
    });

    testWidgets('luồng xoá thường KHÔNG hứa mở form ghi nợ', (tester) async {
      await pump(tester, paymentCount: 3, paidTotal: 500000);

      expect(find.textContaining('ghi lại đúng chiều'), findsNothing);
    });
  });

  group('dark mode', () {
    testWidgets('render được và số lần trả vẫn đọc được bằng chữ', (
      tester,
    ) async {
      await pump(tester, paymentCount: 4, paidTotal: 800000, dark: true);

      expect(find.text('Xoá khoản nợ và 4 lần trả?'), findsOneWidget);
      expect(find.textContaining(money('800.000')), findsOneWidget);
      expect(find.text(plusMoney('1.000.000')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('showDeleteDebtDialog trả về lựa chọn của người dùng', () {
    Future<bool?> open(WidgetTester tester, {required String tapLabel}) async {
      bool? result;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [currencySymbolProvider.overrideWithValue('đ')],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showDeleteDebtDialog(
                      context,
                      debt: lend,
                      contactName: 'Anh Tuấn',
                      paymentCount: 4,
                      paidTotal: 800000,
                    );
                  },
                  child: const Text('mở hộp thoại'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('mở hộp thoại'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(tapLabel));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('"Xoá" -> true', (tester) async {
      expect(await open(tester, tapLabel: 'Xoá'), isTrue);
    });

    testWidgets('"Huỷ" -> false', (tester) async {
      expect(await open(tester, tapLabel: 'Huỷ'), isFalse);
    });
  });
}
