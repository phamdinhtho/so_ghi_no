import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/features/delete_settled/delete_selection_bar.dart';
import 'package:so_ghi_no/features/delete_settled/delete_settled_dialog.dart';
import 'package:so_ghi_no/features/delete_settled/delete_settled_plan.dart';

import '../../support/money_chars.dart';

/// `BF-DEBT-05` — what the bulk-delete confirmation says, and what each button
/// hands back. The last screen between a tap and rows gone for good, with no
/// undo anywhere (`BR-50`, Rule 10).
void main() {
  DeleteSettledPlan plan({
    Set<int> debtIds = const {1, 2, 3},
    int paymentCount = 7,
    int lendPrincipal = 1000000,
    int borrowPrincipal = 400000,
    bool wholeContact = false,
  }) => (
    debtIds: debtIds,
    paymentCount: paymentCount,
    lendPrincipal: lendPrincipal,
    borrowPrincipal: borrowPrincipal,
    wholeContact: wholeContact,
  );

  /// Opens the dialog through the real `showDeleteSettledDialog` so the value a
  /// button pops is exactly what the action would receive. `ProviderScope` +
  /// real theme: `MoneyText` reads the currency provider and a
  /// `ThemeExtension`.
  Future<List<DeleteSettledChoice?>> open(
    WidgetTester tester,
    DeleteSettledPlan p, {
    bool dark = false,
  }) async {
    final results = <DeleteSettledChoice?>[];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => results.add(
                  await showDeleteSettledDialog(
                    context,
                    plan: p,
                    contactName: 'Nam',
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  group('nêu cái gì và bao nhiêu (BR-50)', () {
    testWidgets('số khoản, số lần trả, "không hoàn tác", nút xuất trước '
        '(AC-DEBT-05-04)', (tester) async {
      await open(tester, plan());

      expect(find.text('Xoá 3 khoản đã tất toán?'), findsOneWidget);
      expect(find.text('Kèm theo 7 lần trả đã ghi.'), findsOneWidget);
      expect(find.text('Không hoàn tác được.'), findsOneWidget);
      expect(find.text('Xuất sổ trước'), findsOneWidget);
    });

    testWidgets('gốc hai chiều tách riêng, có chữ nói chiều, KHÔNG có số gộp '
        '(AC-DEBT-05-05, BR-21)', (tester) async {
      await open(tester, plan());

      expect(find.text('Gốc Nam vay của bạn'), findsOneWidget);
      expect(find.text(plusMoney('1.000.000')), findsOneWidget);
      expect(find.text('Gốc bạn vay của Nam'), findsOneWidget);
      expect(find.text(minusMoney('400.000')), findsOneWidget);
      // Hai con số mà một phép gộp hay bù trừ sẽ sinh ra, ở mọi dạng dấu.
      for (final digits in ['1.400.000', '600.000']) {
        expect(find.text(money(digits)), findsNothing);
        expect(find.text(plusMoney(digits)), findsNothing);
        expect(find.text(minusMoney(digits)), findsNothing);
      }
      // Lịch sử không phải số còn nợ: không nhãn phải thu / phải trả.
      expect(find.textContaining('phải thu'), findsNothing);
      expect(find.textContaining('phải trả'), findsNothing);
    });

    testWidgets('chỉ một chiều có số thì chỉ một dòng — không in "0 đ"', (
      tester,
    ) async {
      await open(tester, plan(borrowPrincipal: 0));

      expect(find.text('Gốc Nam vay của bạn'), findsOneWidget);
      expect(find.text('Gốc bạn vay của Nam'), findsNothing);
      expect(find.text(money('0')), findsNothing);
      expect(find.text(minusMoney('0')), findsNothing);
    });
  });

  group('xoá luôn đối tác (REQ-7, REQ-7.1)', () {
    testWidgets('wholeContact: có ô, và ô đang TẮT (AC-DEBT-05-07, BR-08)', (
      tester,
    ) async {
      final results = await open(tester, plan(wholeContact: true));

      final tile = tester.widget<CheckboxListTile>(
        find.byType(CheckboxListTile),
      );
      expect(tile.value, isFalse);
      expect(find.text('Xoá luôn Nam khỏi sổ'), findsOneWidget);

      // Không bật ô mà bấm Xoá → chỉ xoá khoản.
      await tester.tap(find.widgetWithText(FilledButton, 'Xoá'));
      await tester.pumpAndSettle();
      expect(results, [DeleteSettledChoice.deleteDebts]);
    });

    testWidgets('bật ô: tiêu đề nêu tên người, Xoá trả deleteDebtsAndContact', (
      tester,
    ) async {
      final results = await open(tester, plan(wholeContact: true));

      await tester.tap(find.text('Xoá luôn Nam khỏi sổ'));
      await tester.pumpAndSettle();
      expect(find.text('Xoá Nam và 3 khoản?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Xoá'));
      await tester.pumpAndSettle();
      expect(results, [DeleteSettledChoice.deleteDebtsAndContact]);
    });

    testWidgets('không wholeContact: KHÔNG có ô (AC-DEBT-05-10)', (
      tester,
    ) async {
      await open(tester, plan());

      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.textContaining('Xoá luôn'), findsNothing);
    });
  });

  group('mỗi nút trả về đúng lựa chọn', () {
    testWidgets('Huỷ → cancel (AC-DEBT-05-12)', (tester) async {
      final results = await open(tester, plan());
      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();
      expect(results, [DeleteSettledChoice.cancel]);
    });

    testWidgets('chạm ra ngoài → null, tức không xoá', (tester) async {
      final results = await open(tester, plan());
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(results, [null]);
    });

    testWidgets('Xuất sổ trước → exportFirst (REQ-6.2)', (tester) async {
      final results = await open(tester, plan());
      await tester.tap(find.text('Xuất sổ trước'));
      await tester.pumpAndSettle();
      expect(results, [DeleteSettledChoice.exportFirst]);
    });

    testWidgets('dark mode: dựng được, đủ hai dòng gốc', (tester) async {
      await open(tester, plan(wholeContact: true), dark: true);

      expect(tester.takeException(), isNull);
      expect(find.text(plusMoney('1.000.000')), findsOneWidget);
      expect(find.text(minusMoney('400.000')), findsOneWidget);
    });
  });

  group('DeleteSelectionBar (REQ-3, REQ-3.2)', () {
    Future<({List<String> taps})> pumpBar(
      WidgetTester tester, {
      required int selectedCount,
      bool allSelected = false,
    }) async {
      final taps = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            bottomNavigationBar: DeleteSelectionBar(
              selectedCount: selectedCount,
              allSelected: allSelected,
              onToggleAll: () => taps.add('toggle'),
              onDelete: () => taps.add('delete'),
            ),
          ),
        ),
      );
      return (taps: taps);
    }

    testWidgets('0 khoản: Xoá bị vô hiệu, không mở gì (AC-DEBT-05-18)', (
      tester,
    ) async {
      final bar = await pumpBar(tester, selectedCount: 0);

      expect(find.text('Chưa chọn khoản nào'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Xoá'),
      );
      expect(button.onPressed, isNull);
      await tester.tap(find.widgetWithText(FilledButton, 'Xoá'));
      expect(bar.taps, isEmpty);
    });

    testWidgets('có khoản: đếm đúng, Xoá gọi onDelete', (tester) async {
      final bar = await pumpBar(tester, selectedCount: 2);

      expect(find.text('Đang chọn 2 khoản'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Xoá'));
      expect(bar.taps, ['delete']);
    });

    testWidgets('nhãn Chọn tất cả ↔ Bỏ chọn tất cả', (tester) async {
      final bar = await pumpBar(tester, selectedCount: 1);
      expect(find.text('Chọn tất cả'), findsOneWidget);
      await tester.tap(find.text('Chọn tất cả'));
      expect(bar.taps, ['toggle']);

      await pumpBar(tester, selectedCount: 3, allSelected: true);
      expect(find.text('Bỏ chọn tất cả'), findsOneWidget);
      expect(find.text('Chọn tất cả'), findsNothing);
    });
  });
}
