import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/features/interest_core/interest_draft.dart';
import 'package:so_ghi_no/features/interest_core/interest_section.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

/// `InterestSection` — the Lãi suất card of the debt form (`BF-DEBT-04`,
/// `REQ-1`…`REQ-4`, mock ①②④). Real theme, so the tests see what the user sees.
///
/// The section is *controlled*, so a tiny host keeps the draft and hands every
/// change back — exactly what the create and edit screens do.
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
                  lockedReason: locked
                      ? 'Đã có lần trả nên không đổi được.'
                      : null,
                  showErrors: showErrors,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder rateField() => find.byType(TextField).first;

  group(
    'lãi 0% (mặc định) — chỉ MỘT dòng, không hỏi gì thêm (AC-DEBT-04-41)',
    () {
      testWidgets('chỉ có ô lãi suất, đơn vị và câu gợi ý', (tester) async {
        await pump(tester);

        expect(find.text('Lãi suất'), findsOneWidget);
        expect(find.text('Tháng'), findsOneWidget);
        expect(find.text('Năm'), findsOneWidget);
        expect(find.text('Để 0% nếu không tính lãi.'), findsOneWidget);
        // Không kỳ hạn, không cách tính, không xem trước, không nút làm tròn.
        expect(find.text('Kỳ hạn (tháng)'), findsNothing);
        expect(find.text('Cách tính'), findsNothing);
        expect(find.text('Làm tròn'), findsNothing);
        expect(find.byType(ChoiceChip), findsNothing);
      });

      testWidgets('gõ 0 hoặc 0,0000 vẫn là không lãi', (tester) async {
        await pump(tester);

        await tester.enterText(rateField(), '0,0000');
        await tester.pump();

        expect(draft.isOn, isFalse);
        expect(find.text('Kỳ hạn (tháng)'), findsNothing);
      });
    },
  );

  group('nhập lãi > 0 — phần cơ bản mở ra tại chỗ (AC-DEBT-04-16)', () {
    testWidgets('hiện kỳ hạn, cách tính và các mốc gợi ý 6·12·24·36·60', (
      tester,
    ) async {
      await pump(tester);

      await tester.enterText(rateField(), '2,78');
      await tester.pump();

      expect(draft.ratePpm, 27800);
      expect(find.text('Kỳ hạn (tháng)'), findsOneWidget);
      for (final months in ['6', '12', '24', '36', '60']) {
        expect(
          find.widgetWithText(ChoiceChip, months),
          findsOneWidget,
          reason: months,
        );
      }
      expect(find.widgetWithText(ChoiceChip, 'Khác…'), findsOneWidget);
      expect(find.text('Cách tính'), findsOneWidget);
      expect(find.textContaining('Giảm dần'), findsOneWidget);
      expect(find.textContaining('Cố định'), findsOneWidget);
      expect(find.text('Để 0% nếu không tính lãi.'), findsNothing);
    });

    testWidgets(
      'chưa chọn kỳ hạn: nhắc NHẸ, chưa đỏ; sau khi bấm Lưu mới báo lỗi',
      (tester) async {
        await pump(tester, initial: const InterestDraft(rateText: '2,78'));

        expect(find.textContaining('Ghi hoặc chọn kỳ hạn'), findsOneWidget);
        expect(draft.toTerms(), isNull);

        await pump(
          tester,
          initial: const InterestDraft(rateText: '2,78'),
          showErrors: true,
        );
        await tester.pump();
        // Cùng một câu, nay có biểu tượng lỗi đi kèm.
        expect(find.textContaining('Ghi hoặc chọn kỳ hạn'), findsOneWidget);
      },
    );

    testWidgets('chọn chip 12 → draft có kỳ hạn 12 và toTerms hợp lệ', (
      tester,
    ) async {
      await pump(tester, initial: const InterestDraft(rateText: '2,78'));

      await tester.tap(find.widgetWithText(ChoiceChip, '12'));
      await tester.pump();

      expect(draft.termMonths, 12);
      expect(draft.toTerms()!.ratePpm, 27800);
      expect(find.textContaining('Ghi hoặc chọn kỳ hạn'), findsNothing);
    });

    testWidgets('"Khác…" mở ô nhập số tháng và nhận số tự do', (tester) async {
      await pump(tester, initial: const InterestDraft(rateText: '2,78'));

      await tester.tap(find.widgetWithText(ChoiceChip, 'Khác…'));
      await tester.pump();
      expect(find.text('Số tháng'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Số tháng'), '18');
      await tester.pump();

      expect(draft.termMonths, 18);
    });

    testWidgets('đổi đơn vị sang Năm và cách tính sang Cố định', (
      tester,
    ) async {
      await pump(
        tester,
        initial: const InterestDraft(rateText: '33,36', termMonths: 6),
      );

      await tester.tap(find.text('Năm'));
      await tester.pump();
      expect(draft.unit, InterestRateUnit.year);

      await tester.tap(find.textContaining('Cố định'));
      await tester.pump();
      expect(draft.method, InterestMethod.fixed);
      expect(find.textContaining('không giảm khi trả bớt gốc'), findsOneWidget);
    });
  });

  group(
    'AC-DEBT-04-52 — không nhập quá 4 số thập phân, không làm tròn thầm',
    () {
      testWidgets('gõ 2,78912 bị chặn tại ô, ô giữ nguyên giá trị trước', (
        tester,
      ) async {
        await pump(tester);

        await tester.enterText(rateField(), '2,7891');
        await tester.pump();
        expect(draft.rateText, '2,7891');

        await tester.enterText(rateField(), '2,78912');
        await tester.pump();

        expect(
          draft.rateText,
          '2,7891',
          reason: 'chữ số thứ 5 không được nhận',
        );
      });

      testWidgets('không gõ được số âm hay chữ', (tester) async {
        await pump(tester);

        await tester.enterText(rateField(), '-2');
        await tester.pump();
        expect(draft.rateText, '');

        await tester.enterText(rateField(), 'abc');
        await tester.pump();
        expect(draft.rateText, '');
      });
    },
  );

  group('cảnh báo vượt trần 20%/năm (AC-DEBT-04-09, BR-58)', () {
    testWidgets('2,78%/tháng = 33,36%/năm → có cảnh báo, VẪN cho lưu', (
      tester,
    ) async {
      await pump(
        tester,
        initial: const InterestDraft(rateText: '2,78', termMonths: 12),
      );

      expect(find.textContaining('33,36%/năm'), findsOneWidget);
      expect(find.textContaining('Điều 468'), findsOneWidget);
      expect(find.textContaining('không tư vấn pháp luật'), findsOneWidget);
      // Không chặn: toTerms vẫn ra điều khoản hợp lệ.
      expect(draft.toTerms(), isNotNull);
    });

    testWidgets('1%/tháng = 12%/năm → KHÔNG cảnh báo', (tester) async {
      await pump(
        tester,
        initial: const InterestDraft(rateText: '1', termMonths: 12),
      );

      expect(find.textContaining('Điều 468'), findsNothing);
    });

    testWidgets(
      'nhập theo năm: 33,36%/năm cũng cảnh báo, đúng 20%/năm thì không',
      (tester) async {
        await pump(
          tester,
          initial: const InterestDraft(
            rateText: '20',
            unit: InterestRateUnit.year,
            termMonths: 12,
          ),
        );
        expect(find.textContaining('Điều 468'), findsNothing);

        await tester.enterText(rateField(), '20,01');
        await tester.pump();
        expect(find.textContaining('Điều 468'), findsOneWidget);
      },
    );
  });

  group(
    'xem trước — số liệu đến từ DebtCalc, 4 số thập phân (AC-DEBT-04-02, -15, -17)',
    () {
      const ready = InterestDraft(rateText: '2,78', termMonths: 12);

      testWidgets(
        '10.000.000đ · 2,78%/tháng · 12 tháng: 278.000 một tháng, 3.336.000 cả kỳ',
        (tester) async {
          await pump(tester, initial: ready);

          expect(find.text(money('278.000,0000')), findsOneWidget);
          expect(find.text(money('3.336.000,0000')), findsOneWidget);
          expect(find.text(money('13.336.000,0000')), findsOneWidget);
          expect(find.text('Lãi giữ 4 số thập phân.'), findsOneWidget);
        },
      );

      testWidgets(
        'bấm Làm tròn: cùng số hiện thành đồng nguyên, bấm lại về 4 số thập phân',
        (tester) async {
          await pump(
            tester,
            // 12345678đ · 1%/tháng · 6 tháng → lãi lẻ.
            initial: const InterestDraft(rateText: '1', termMonths: 6),
            principal: 12345678,
          );

          expect(find.text(money('740.740,6800')), findsOneWidget);

          await tester.tap(find.widgetWithText(FilterChip, 'Làm tròn'));
          await tester.pump();

          expect(find.text(money('740.741')), findsOneWidget);
          expect(find.text(money('740.740,6800')), findsNothing);
          expect(find.text('Đã làm tròn về đồng.'), findsOneWidget);

          await tester.tap(find.widgetWithText(FilterChip, 'Làm tròn'));
          await tester.pump();
          expect(find.text(money('740.740,6800')), findsOneWidget);
        },
      );

      testWidgets('chưa nhập số tiền: nói rõ thay vì hiện 0', (tester) async {
        await pump(tester, initial: ready, principal: null);

        expect(find.text('Nhập số tiền để xem lãi dự kiến.'), findsOneWidget);
        expect(find.text('Làm tròn'), findsNothing);
      });

      testWidgets('số tiền vượt giới hạn tính lãi: báo, không crash', (
        tester,
      ) async {
        await pump(tester, initial: ready, principal: 999999999999999);

        expect(find.textContaining('Khoản có lãi tối đa'), findsOneWidget);
      });

      testWidgets(
        'hạn trả gõ tay khác kỳ hạn: lãi tính theo hạn trả thực, hiện "≈ n tháng"',
        (tester) async {
          await pump(
            tester,
            initial: ready, // kỳ hạn 12
            dueDate: '2027-03-21', // gõ tay: đúng 6 tháng
          );

          expect(
            find.textContaining('≈ 6 tháng kể từ ngày phát sinh'),
            findsOneWidget,
          );
          // 6 tháng × 278.000, không phải 12.
          expect(find.text(money('1.668.000,0000')), findsOneWidget);
        },
      );

      testWidgets(
        'hạn trả khớp kỳ hạn: "Đáo hạn dd/MM/yyyy — điền vào Hạn trả"',
        (tester) async {
          await pump(tester, initial: ready, dueDate: '2027-09-21');

          expect(find.textContaining('Đáo hạn 21/09/2027'), findsOneWidget);
          expect(find.textContaining('≈'), findsNothing);
        },
      );
    },
  );

  group('khoá sau lần trả đầu tiên (AC-DEBT-04-10, REQ-3.1)', () {
    testWidgets('chỉ đọc: hiện điều khoản đang có và LÝ DO, không có ô nhập', (
      tester,
    ) async {
      await pump(
        tester,
        initial: const InterestDraft(rateText: '2,78', termMonths: 12),
        locked: true,
      );

      expect(find.byType(TextField), findsNothing);
      expect(find.byType(SegmentedButton<InterestRateUnit>), findsNothing);
      expect(
        find.text('2,78%/tháng · 12 tháng · giảm dần theo nợ hiện tại'),
        findsOneWidget,
      );
      expect(find.text('Đã có lần trả nên không đổi được.'), findsOneWidget);
    });

    testWidgets(
      'khoá mà khoản không có lãi: nói "Không có lãi", vẫn kèm lý do',
      (tester) async {
        await pump(tester, locked: true);

        expect(find.text('Không có lãi'), findsOneWidget);
        expect(find.text('Đã có lần trả nên không đổi được.'), findsOneWidget);
      },
    );
  });

  group('giao diện tối', () {
    testWidgets('render đủ ở dark mode, cảnh báo vẫn đọc được', (tester) async {
      await pump(
        tester,
        initial: const InterestDraft(rateText: '2,78', termMonths: 12),
        dark: true,
      );

      expect(find.textContaining('Điều 468'), findsOneWidget);
      expect(find.text(money('3.336.000,0000')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
