import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/features/interest_core/interest_draft.dart';
import 'package:so_ghi_no/features/interest_core/interest_section.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

/// `InterestSection` and the advanced tier (`BF-DEBT-04` lát 2, `REQ-5`…`REQ-8`,
/// mock ④): the one button, the count and chips that keep what is switched on in
/// view, "Cố định" dimmed while compounding, and a preview that follows the
/// options. The advanced *screen* itself is tested in
/// `interest_advanced_screen_test.dart`.
///
/// Preview numbers are computed by hand: 10.000.000đ, 2%/tháng, from 21/09/2026.
void main() {
  late InterestDraft draft;

  Future<void> pump(
    WidgetTester tester, {
    InterestDraft initial = const InterestDraft(),
    int? principal = 10000000,
    String date = '2026-09-21',
    String? dueDate,
    bool locked = false,
    bool showErrors = false,
    bool dark = false,
  }) async {
    draft = initial;
    tester.view
      ..physicalSize = const Size(800, 3600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currencySymbolProvider.overrideWithValue('đ'),
          // These tests are about the 4-decimal figures: the switch turned on.
          showInterestDecimalsProvider.overrideWithValue(true),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => SingleChildScrollView(
                child: InterestSection(
                  draft: draft,
                  onChanged: (next) => setState(() => draft = next),
                  principal: principal,
                  date: date,
                  dueDate: dueDate,
                  locked: locked,
                  lockedReason: locked ? 'Đã có lần trả.' : null,
                  showErrors: showErrors,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  const ready = InterestDraft(rateText: '2', termMonths: 3);
  final button = find.byKey(const ValueKey('interest-advanced-button'));
  Finder key(String name) => find.byKey(ValueKey(name));

  /// Opens the advanced screen from the card, runs [act] on it, and taps Xong.
  Future<void> viaAdvanced(
    WidgetTester tester,
    Future<void> Function() act,
  ) async {
    await tester.tap(button);
    await tester.pumpAndSettle();
    await act();
    await tester.tap(key('advanced-done'));
    await tester.pumpAndSettle();
  }

  group('nút "Tuỳ chọn nâng cao" — chỉ khi đã có lãi (REQ-5, BR-77 (b))', () {
    testWidgets('lãi 0%: không có nút, không có gì về nâng cao', (
      tester,
    ) async {
      await pump(tester);

      expect(button, findsNothing);
      expect(find.text('Tuỳ chọn nâng cao'), findsNothing);
    });

    testWidgets('lãi > 0: có nút, chưa chip, chưa số đếm, có dòng gợi ý', (
      tester,
    ) async {
      await pump(tester, initial: ready);

      expect(button, findsOneWidget);
      expect(find.text('Tuỳ chọn nâng cao'), findsOneWidget);
      expect(key('interest-advanced-count'), findsNothing);
      expect(find.byType(ActionChip), findsNothing);
      expect(find.textContaining('Đa số khoản không cần'), findsOneWidget);
    });

    testWidgets('tiêu đề nút không bị cắt khi có số đếm (tìm ra trên máy ảo: '
        '"Tuỳ chọn nâng c…")', (tester) async {
      await pump(tester, initial: ready.copyWith(overdueRateText: '5'));

      // maxLines 1 + ellipsis: nếu tiêu đề bị chia mất chỗ (trước đây nó chỉ
      // được NỬA chỗ trống, nửa kia là Spacer) thì đoạn chữ sẽ tràn dòng.
      final render = tester.renderObject<RenderParagraph>(
        find.text('Tuỳ chọn nâng cao'),
      );
      expect(render.didExceedMaxLines, isFalse);
    });

    testWidgets('xoá lãi về 0 thì nút biến mất', (tester) async {
      await pump(tester, initial: ready);
      expect(button, findsOneWidget);

      await tester.enterText(find.byType(TextField).first, '0');
      await tester.pump();

      expect(button, findsNothing);
    });
  });

  group('thứ đã bật vẫn hiện khi màn nâng cao đóng (REQ-6, AC-42)', () {
    testWidgets('bật lãi kép + xác nhận: chip "Lãi kép" và số đếm 1', (
      tester,
    ) async {
      await pump(tester, initial: ready);

      await viaAdvanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
        await tester.tap(key('advanced-compound-agreed'));
        await tester.pump();
      });

      expect(draft.compound, isTrue);
      expect(draft.compoundAgreed, isTrue);
      expect(find.widgetWithText(ActionChip, 'Lãi kép'), findsOneWidget);
      expect(
        find.descendant(
          of: key('interest-advanced-count'),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Đa số khoản không cần'), findsNothing);
    });

    testWidgets('hai mục cùng bật: hai chip và số đếm 2', (tester) async {
      await pump(tester, initial: ready);

      await viaAdvanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
        await tester.tap(key('advanced-compound-agreed'));
        await tester.pump();
        await tester.enterText(key('advanced-overdue-rate'), '5');
        await tester.pump();
      });

      expect(find.widgetWithText(ActionChip, 'Lãi kép'), findsOneWidget);
      expect(
        find.widgetWithText(ActionChip, 'Quá hạn 5%/tháng'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('interest-advanced-count'),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('chạm một chip mở lại màn nâng cao, đúng trạng thái đang có', (
      tester,
    ) async {
      await pump(tester, initial: ready.copyWith(overdueRateText: '5'));

      await tester.tap(find.widgetWithText(ActionChip, 'Quá hạn 5%/tháng'));
      await tester.pumpAndSettle();

      expect(find.text('Tuỳ chọn nâng cao'), findsWidgets);
      expect(
        tester.widget<TextField>(key('advanced-overdue-rate')).controller!.text,
        '5',
      );
    });

    testWidgets('tắt lại trong màn thì chip và số đếm mất theo', (
      tester,
    ) async {
      await pump(tester, initial: ready.copyWith(overdueRateText: '5'));
      expect(
        find.widgetWithText(ActionChip, 'Quá hạn 5%/tháng'),
        findsOneWidget,
      );

      await viaAdvanced(tester, () async {
        await tester.enterText(key('advanced-overdue-rate'), '');
        await tester.pump();
      });

      expect(find.byType(ActionChip), findsNothing);
      expect(key('interest-advanced-count'), findsNothing);
    });

    testWidgets('từ hạn trả: chip riêng, và lãi quá hạn đã gõ bị bỏ', (
      tester,
    ) async {
      await pump(
        tester,
        initial: ready.copyWith(overdueRateText: '5'),
        dueDate: '2026-12-21',
      );

      await viaAdvanced(tester, () async {
        await tester.tap(find.text('Từ hạn trả'));
        await tester.pump();
      });

      expect(
        find.widgetWithText(ActionChip, 'Tính từ hạn trả'),
        findsOneWidget,
      );
      expect(find.textContaining('Quá hạn 5%'), findsNothing);
      expect(draft.overdueRateText, isEmpty);
    });

    testWidgets('không đụng vào lãi suất, kỳ hạn, cách tính đã nhập ở thẻ', (
      tester,
    ) async {
      await pump(tester, initial: ready);

      await viaAdvanced(tester, () async {
        await tester.tap(key('advanced-compound'));
        await tester.pump();
      });

      expect(draft.rateText, '2');
      expect(draft.termMonths, 3);
      expect(draft.method, InterestMethod.declining);
    });
  });

  group('"Cố định" mờ kèm lý do khi lãi kép đang bật (AC-54, REQ-5.3)', () {
    SegmentedButton<InterestMethod> methods(WidgetTester tester) =>
        tester.widget(find.byType(SegmentedButton<InterestMethod>));

    testWidgets('lãi kép tắt: cả hai cách tính chọn được', (tester) async {
      await pump(tester, initial: ready);

      expect(methods(tester).segments.every((s) => s.enabled), isTrue);
      expect(find.textContaining('Lãi kép đang bật'), findsNothing);
    });

    testWidgets(
      'lãi kép bật: "Cố định" mờ, "Giảm dần" vẫn chọn được, có lý do',
      (tester) async {
        await pump(
          tester,
          initial: ready.copyWith(compound: true, compoundAgreed: true),
        );

        final segments = methods(tester).segments;
        expect(
          segments.firstWhere((s) => s.value == InterestMethod.fixed).enabled,
          isFalse,
        );
        expect(
          segments
              .firstWhere((s) => s.value == InterestMethod.declining)
              .enabled,
          isTrue,
        );
        expect(find.textContaining('Lãi kép đang bật'), findsOneWidget);
        expect(
          find.text('Cố định\ntrên nợ ban đầu'),
          findsOneWidget,
          reason: 'mờ chứ không biến mất',
        );
      },
    );

    testWidgets('chạm "Cố định" khi đang kép không đổi cách tính', (
      tester,
    ) async {
      await pump(
        tester,
        initial: ready.copyWith(compound: true, compoundAgreed: true),
      );

      await tester.tap(find.text('Cố định\ntrên nợ ban đầu'));
      await tester.pump();

      expect(draft.method, InterestMethod.declining);
    });
  });

  group('xem trước theo tuỳ chọn — vẫn từ DebtCalc (REQ-7)', () {
    testWidgets(
      'không tuỳ chọn: 200.000 một tháng, 600.000 cả kỳ (như lát 1)',
      (tester) async {
        await pump(tester, initial: ready);

        expect(find.text(money('200.000,0000')), findsOneWidget);
        expect(find.text(money('600.000,0000')), findsOneWidget);
        expect(find.text(money('10.600.000,0000')), findsOneWidget);
      },
    );

    testWidgets('lãi kép: cả kỳ LỚN HƠN lãi đơn — 612.080 thay vì 600.000 '
        '(AC-24)', (tester) async {
      await pump(
        tester,
        initial: ready.copyWith(compound: true, compoundAgreed: true),
      );

      // 10.000.000 × (1,02³ − 1) = 612.080.
      expect(find.text(money('612.080,0000')), findsOneWidget);
      expect(find.text(money('10.612.080,0000')), findsOneWidget);
      expect(find.text(money('600.000,0000')), findsNothing);
      // Tháng đầu chưa có gì để nhập gốc: vẫn 200.000.
      expect(find.text(money('200.000,0000')), findsOneWidget);
    });

    testWidgets(
      'lãi quá hạn: thêm dòng "Lãi một tháng sau hạn" theo lãi quá hạn '
      '(AC-25)',
      (tester) async {
        // Hạn trả 21/12/2026 = đáo hạn kỳ 3 tháng, đúng cái form điền sẵn.
        await pump(
          tester,
          initial: ready.copyWith(overdueRateText: '5'),
          dueDate: '2026-12-21',
        );

        // Cả kỳ tới hạn vẫn theo 2%: 600.000. Tháng sau hạn theo 5%: 500.000.
        expect(find.text(money('600.000,0000')), findsOneWidget);
        expect(
          find.text('Lãi một tháng sau hạn (lãi quá hạn)'),
          findsOneWidget,
        );
        expect(find.text(money('500.000,0000')), findsOneWidget);
      },
    );

    testWidgets(
      'lãi kép CHƯA xác nhận: xem trước vẫn hiện số, không đổ lỗi cho ô số tiền '
      '(tìm ra trên máy ảo)',
      (tester) async {
        await pump(tester, initial: ready.copyWith(compound: true));

        // Chưa tick xác nhận nên chưa LƯU được — nhưng vẫn TÍNH được.
        expect(find.text(money('612.080,0000')), findsOneWidget);
        expect(find.text('Nhập số tiền để xem lãi dự kiến.'), findsNothing);
      },
    );

    testWidgets(
      'lãi quá hạn mà khoản CHƯA có hạn trả: nói chưa áp dụng, không giả vờ '
      'lấy lãi trong hạn làm lãi quá hạn (BR-66)',
      (tester) async {
        await pump(
          tester,
          initial: ready.copyWith(overdueRateText: '5'),
          dueDate: null,
        );

        expect(
          find.text('Chưa có Hạn trả nên lãi quá hạn chưa áp dụng.'),
          findsOneWidget,
        );
        expect(find.text('Lãi một tháng sau hạn (lãi quá hạn)'), findsNothing);
      },
    );

    testWidgets('không có lãi quá hạn thì không có dòng đó', (tester) async {
      await pump(tester, initial: ready);

      expect(find.textContaining('sau hạn'), findsNothing);
    });

    testWidgets('từ hạn trả: nói CHƯA CÓ LÃI TRƯỚC HẠN, chỉ hiện tháng sau hạn '
        '(AC-07)', (tester) async {
      await pump(
        tester,
        initial: ready.copyWith(startsFrom: InterestStart.dueDate),
        dueDate: '2026-12-21',
      );

      expect(find.text('Chưa có lãi trước hạn trả.'), findsOneWidget);
      expect(find.text('Lãi một tháng sau hạn'), findsOneWidget);
      expect(find.text(money('200.000,0000')), findsOneWidget);
      // Không có con số "cả kỳ": trước hạn là 0, không phải 600.000.
      expect(find.text('Lãi dự kiến cả kỳ'), findsNothing);
      expect(find.text('Tổng phải trả dự kiến'), findsNothing);
      expect(find.text(money('600.000,0000')), findsNothing);
    });

    testWidgets('từ hạn trả mà chưa có hạn trả: xem trước nói cần hạn trả', (
      tester,
    ) async {
      await pump(
        tester,
        initial: ready.copyWith(startsFrom: InterestStart.dueDate),
        dueDate: null,
      );

      expect(find.text('Cần có Hạn trả để xem lãi.'), findsOneWidget);
    });

    testWidgets('bấm Làm tròn áp cho cả các dòng mới', (tester) async {
      await pump(
        tester,
        initial: ready.copyWith(overdueRateText: '5'),
        principal: 12345678,
      );

      await tester.tap(find.widgetWithText(FilterChip, 'Làm tròn'));
      await tester.pump();

      expect(find.textContaining(',0000'), findsNothing);
      expect(find.text('Đã làm tròn về đồng.'), findsOneWidget);
    });
  });

  group('cảnh báo và lỗi hiện ở thẻ khi màn nâng cao đóng (AC-56, AC-57)', () {
    testWidgets('lãi quá hạn quy ra > 20%/năm: cảnh báo nêu rõ lãi quá hạn', (
      tester,
    ) async {
      await pump(
        tester,
        initial: const InterestDraft(
          rateText: '1',
          termMonths: 3,
          overdueRateText: '2',
        ),
      );

      expect(
        find.textContaining('Lãi quá hạn 2%/tháng = 24%/năm'),
        findsOneWidget,
      );
    });

    testWidgets('lãi trong hạn vượt trần thì KHÔNG dán nhãn "quá hạn"', (
      tester,
    ) async {
      await pump(
        tester,
        initial: const InterestDraft(rateText: '2,78', termMonths: 12),
      );

      expect(find.textContaining('Điều 468'), findsOneWidget);
      expect(find.textContaining('Lãi quá hạn'), findsNothing);
    });

    testWidgets('kép chưa xác nhận: thẻ nói cần xác nhận', (tester) async {
      await pump(tester, initial: ready.copyWith(compound: true));

      expect(
        find.textContaining('xác nhận hai bên đã thoả thuận'),
        findsOneWidget,
      );
    });

    testWidgets('từ hạn trả mà thiếu hạn trả: thẻ nói cần Hạn trả (AC-57)', (
      tester,
    ) async {
      await pump(
        tester,
        initial: ready.copyWith(startsFrom: InterestStart.dueDate),
        dueDate: null,
      );

      expect(find.text(InterestDraft.dueDateRequired), findsOneWidget);
    });

    testWidgets('có hạn trả thì hết lỗi', (tester) async {
      await pump(
        tester,
        initial: ready.copyWith(startsFrom: InterestStart.dueDate),
        dueDate: '2026-12-21',
      );

      expect(find.text(InterestDraft.dueDateRequired), findsNothing);
    });

    testWidgets('lỗi hiện đủ khi showErrors (sau một lần lưu hỏng)', (
      tester,
    ) async {
      await pump(
        tester,
        initial: ready.copyWith(compound: true),
        showErrors: true,
      );

      expect(
        find.textContaining('xác nhận hai bên đã thoả thuận'),
        findsOneWidget,
      );
    });
  });

  group('khoá sau lần trả đầu: chỉ đọc, đủ mọi tuỳ chọn (REQ-8, AC-58)', () {
    testWidgets('không có nút, và dòng mô tả nêu đủ lãi kép', (tester) async {
      await pump(
        tester,
        locked: true,
        initial: ready.copyWith(compound: true, compoundAgreed: true),
      );

      expect(button, findsNothing);
      expect(find.textContaining('lãi kép'), findsOneWidget);
      expect(find.text('Đã có lần trả.'), findsOneWidget);
    });

    testWidgets('nêu đủ lãi quá hạn (đúng đơn vị đã nhập) và mốc từ hạn trả', (
      tester,
    ) async {
      await pump(
        tester,
        locked: true,
        initial: ready.copyWith(
          overdueRateText: '60',
          overdueUnit: InterestRateUnit.year,
        ),
      );
      expect(find.textContaining('quá hạn 60%/năm'), findsOneWidget);

      await pump(
        tester,
        locked: true,
        initial: ready.copyWith(startsFrom: InterestStart.dueDate),
      );
      expect(find.textContaining('tính từ hạn trả'), findsOneWidget);
    });
  });

  group('describeInterestTerms', () {
    const basic = InterestTerms(
      ratePpm: 27800,
      rateUnit: InterestRateUnit.month,
      method: InterestMethod.declining,
      termMonths: 12,
    );

    test('khoản không tuỳ chọn nâng cao: NGUYÊN chuỗi của lát 1', () {
      expect(
        describeInterestTerms(basic),
        '2,78%/tháng · 12 tháng · giảm dần theo nợ hiện tại',
      );
      expect(
        describeInterestTerms(basic.copyWith(method: InterestMethod.fixed)),
        '2,78%/tháng · 12 tháng · cố định trên nợ ban đầu',
      );
    });

    test('nối thêm từng tuỳ chọn, theo thứ tự cố định', () {
      expect(
        describeInterestTerms(
          basic.copyWith(
            compound: true,
            overdueRatePpm: 50000,
            overdueRateUnit: InterestRateUnit.month,
          ),
        ),
        '2,78%/tháng · 12 tháng · giảm dần theo nợ hiện tại · lãi kép · '
        'quá hạn 5%/tháng',
      );
      expect(
        describeInterestTerms(
          basic.copyWith(startsFrom: InterestStart.dueDate),
        ),
        '2,78%/tháng · 12 tháng · giảm dần theo nợ hiện tại · tính từ hạn trả',
      );
    });

    test('lãi quá hạn giữ đúng đơn vị đã nhập, không quy đổi (BR-64)', () {
      expect(
        describeInterestTerms(
          basic.copyWith(
            overdueRatePpm: 333600,
            overdueRateUnit: InterestRateUnit.year,
          ),
        ),
        contains('quá hạn 33,36%/năm'),
      );
    });
  });

  group('giao diện tối', () {
    testWidgets('nút, chip và cảnh báo render đủ ở dark mode', (tester) async {
      await pump(
        tester,
        dark: true,
        initial: const InterestDraft(
          rateText: '1',
          termMonths: 3,
          compound: true,
          compoundAgreed: true,
          overdueRateText: '2',
        ),
      );

      expect(button, findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Lãi kép'), findsOneWidget);
      expect(find.textContaining('Lãi quá hạn 2%/tháng'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('màn hẹp 360 dp không tràn với đủ chip', (tester) async {
      await pump(
        tester,
        initial: ready.copyWith(
          compound: true,
          compoundAgreed: true,
          overdueRateText: '5',
        ),
      );
      tester.view.physicalSize = const Size(360, 3600);
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
