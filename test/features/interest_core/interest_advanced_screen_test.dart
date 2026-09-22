import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/features/interest_core/interest_advanced_screen.dart';
import 'package:so_ghi_no/features/interest_core/interest_draft.dart';

/// `InterestAdvancedScreen` — the advanced tier of interest on a screen of its
/// own (`BF-DEBT-04` `BR-77`, `REQ-5`…`REQ-6`, mock ③). Real theme.
///
/// The screen holds no rule of its own — what may be combined lives on
/// `InterestDraft`, tested in `interest_draft_test.dart` — so what is tested here
/// is what the user *sees and can do*: what is dimmed and why, what is hidden and
/// why, and that whatever was switched on comes back.
void main() {
  const basic = InterestDraft(rateText: '2', termMonths: 12);

  InterestDraft? result;

  /// Opens the screen from a host page, the way the debt form does, and keeps
  /// what it returns in [result].
  Future<void> open(
    WidgetTester tester, {
    InterestDraft draft = basic,
    String? dueDate = '2027-01-01',
    bool dark = false,
  }) async {
    result = null;
    tester.view
      ..physicalSize = const Size(800, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async {
                  result = await InterestAdvancedScreen.open(
                    context,
                    draft: draft,
                    dueDate: dueDate,
                  );
                },
                child: const Text('Mở nâng cao'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở nâng cao'));
    await tester.pumpAndSettle();
  }

  Finder key(String name) => find.byKey(ValueKey(name));

  Future<void> done(WidgetTester tester) async {
    await tester.tap(key('advanced-done'));
    await tester.pumpAndSettle();
  }

  bool switchIsOn(WidgetTester tester) =>
      tester.widget<SwitchListTile>(key('advanced-compound')).value;

  group('mặc định — mọi mục tắt, đúng hành vi lát 1 (BR-77 (a))', () {
    testWidgets('có đủ ba mục và không mục nào đang bật', (tester) async {
      await open(tester);

      expect(find.text('Tuỳ chọn nâng cao'), findsOneWidget);
      expect(find.text('Lãi nâng cao'), findsOneWidget);
      expect(find.text('Lãi kép'), findsOneWidget);
      expect(find.text('Lãi suất quá hạn'), findsOneWidget);
      expect(find.text('Bắt đầu tính lãi'), findsOneWidget);
      expect(switchIsOn(tester), isFalse);
      // Xác nhận thoả thuận chỉ hiện khi bật lãi kép.
      expect(key('advanced-compound-agreed'), findsNothing);
    });

    testWidgets('Xong khi chưa đổi gì trả lại đúng bản đã nhận', (
      tester,
    ) async {
      await open(tester);
      await done(tester);

      expect(result, basic);
    });

    testWidgets('nút back CŨNG trả bản đang sửa, không âm thầm bỏ (REQ-6)', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(key('advanced-compound'));
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.compound, isTrue, reason: 'đã bật thì giữ');
    });
  });

  group('lãi kép — xác nhận và cảnh báo (AC-24, AC-54, REQ-5.1)', () {
    testWidgets('bật kép: hiện ô xác nhận (chưa tick) và cảnh báo pháp lý', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(key('advanced-compound'));
      await tester.pump();

      expect(switchIsOn(tester), isTrue);
      final agreed = tester.widget<CheckboxListTile>(
        key('advanced-compound-agreed'),
      );
      expect(agreed.value, isFalse);
      expect(
        find.text('Hai bên đã thoả thuận nhập lãi vào gốc'),
        findsOneWidget,
      );
      expect(
        find.textContaining('có thể không đòi được theo luật'),
        findsOneWidget,
      );
      expect(find.textContaining('App không tư vấn pháp luật'), findsOneWidget);
    });

    testWidgets('chưa tick thì bản trả về CHƯA lưu được — form sẽ chặn', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(key('advanced-compound'));
      await tester.pump();
      await done(tester);

      expect(result!.compound, isTrue);
      expect(result!.compoundAgreed, isFalse);
      expect(result!.toTerms(), isNull);
      expect(result!.advancedError('2027-01-01'), contains('xác nhận'));
    });

    testWidgets('tick xác nhận thì lưu được', (tester) async {
      await open(tester);

      await tester.tap(key('advanced-compound'));
      await tester.pump();
      await tester.tap(key('advanced-compound-agreed'));
      await tester.pump();
      await done(tester);

      expect(result!.compoundAgreed, isTrue);
      expect(result!.toTerms()!.compound, isTrue);
    });

    testWidgets('tắt kép ẩn ô xác nhận, và bật lại phải tick lại', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(key('advanced-compound'));
      await tester.pump();
      await tester.tap(key('advanced-compound-agreed'));
      await tester.pump();
      await tester.tap(key('advanced-compound'));
      await tester.pump();
      expect(key('advanced-compound-agreed'), findsNothing);

      await tester.tap(key('advanced-compound'));
      await tester.pump();
      final again = tester.widget<CheckboxListTile>(
        key('advanced-compound-agreed'),
      );
      expect(again.value, isFalse);
    });

    testWidgets('cách tính CỐ ĐỊNH: kép hiện MỜ kèm lý do, không biến mất '
        '(AC-54, REQ-5.3)', (tester) async {
      await open(tester, draft: basic.copyWith(method: InterestMethod.fixed));

      final tile = tester.widget<SwitchListTile>(key('advanced-compound'));
      expect(tile.onChanged, isNull, reason: 'mờ, không bật được');
      expect(find.text('Lãi kép'), findsOneWidget, reason: 'không biến mất');
      expect(find.textContaining('giảm dần'), findsWidgets);
      expect(find.textContaining('Đổi cách tính'), findsOneWidget);

      // Chạm vào cũng không bật.
      await tester.tap(key('advanced-compound'));
      await tester.pump();
      expect(switchIsOn(tester), isFalse);
    });

    testWidgets('mở lại khoản đã có kép: đúng trạng thái, đã tick sẵn', (
      tester,
    ) async {
      final saved = InterestDraft.fromTerms(
        const InterestTerms(
          ratePpm: 20000,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 12,
          compound: true,
        ),
      );
      await open(tester, draft: saved);

      expect(switchIsOn(tester), isTrue);
      expect(
        tester.widget<CheckboxListTile>(key('advanced-compound-agreed')).value,
        isTrue,
      );
    });
  });

  group('lãi quá hạn suất riêng (AC-25, AC-56, REQ-5.2)', () {
    Finder overdueField() => key('advanced-overdue-rate');

    testWidgets('gõ lãi quá hạn: đi theo bản trả về, cùng đơn vị đã chọn', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(overdueField(), '5');
      await tester.pump();
      await done(tester);

      final terms = result!.toTerms()!;
      expect(terms.overdueRatePpm, 50000);
      expect(terms.overdueRateUnit, InterestRateUnit.month);
    });

    testWidgets('chọn Năm cho lãi quá hạn, độc lập với lãi trong hạn', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(overdueField(), '60');
      await tester.tap(
        find.descendant(
          of: key('advanced-overdue-unit'),
          matching: find.text('Năm'),
        ),
      );
      await tester.pump();
      await done(tester);

      final terms = result!.toTerms()!;
      expect(terms.rateUnit, InterestRateUnit.month);
      expect(terms.overdueRateUnit, InterestRateUnit.year);
      expect(terms.overdueRatePpm, 600000);
    });

    testWidgets('quá 4 số thập phân không nhập thêm được (như ô lãi cơ bản)', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(overdueField(), '5,1234');
      await tester.pump();
      await tester.enterText(overdueField(), '5,12345');
      await tester.pump();

      final text = tester.widget<TextField>(overdueField()).controller!.text;
      expect(text, '5,1234', reason: 'chữ số thứ năm bị từ chối');
    });

    testWidgets('lãi quá hạn quy ra > 20%/năm: cảnh báo NÊU RÕ là lãi quá hạn, '
        'vẫn cho lưu (AC-56)', (tester) async {
      await open(tester, draft: basic.copyWith(rateText: '1'));

      expect(find.textContaining('cao hơn 20%/năm'), findsNothing);

      await tester.enterText(overdueField(), '2');
      await tester.pump();

      expect(
        find.textContaining('Lãi quá hạn 2%/tháng = 24%/năm'),
        findsOneWidget,
      );
      expect(find.textContaining('App không tư vấn pháp luật'), findsOneWidget);

      await done(tester);
      expect(result!.toTerms(), isNotNull, reason: 'cảnh báo, không chặn');
    });

    testWidgets('không vượt trần thì không cảnh báo', (tester) async {
      await open(tester, draft: basic.copyWith(rateText: '1'));

      await tester.enterText(overdueField(), '1,5');
      await tester.pump();

      expect(find.textContaining('cao hơn 20%/năm'), findsNothing);
    });

    testWidgets('mở lại khoản có lãi quá hạn: hiện đúng số và đơn vị đã nhập', (
      tester,
    ) async {
      await open(
        tester,
        draft: InterestDraft.fromTerms(
          const InterestTerms(
            ratePpm: 20000,
            rateUnit: InterestRateUnit.month,
            method: InterestMethod.declining,
            termMonths: 12,
            overdueRatePpm: 333600,
            overdueRateUnit: InterestRateUnit.year,
          ),
        ),
      );

      expect(
        tester.widget<TextField>(overdueField()).controller!.text,
        '33,36',
      );
      final unit = tester.widget<SegmentedButton<InterestRateUnit>>(
        key('advanced-overdue-unit'),
      );
      expect(unit.selected, {InterestRateUnit.year});
    });
  });

  group('mốc bắt đầu tính (AC-07, AC-55, AC-57, REQ-3.1)', () {
    testWidgets('mặc định: từ ngày phát sinh, có ô lãi quá hạn', (
      tester,
    ) async {
      await open(tester);

      final start = tester.widget<SegmentedButton<InterestStart>>(
        key('advanced-starts-from'),
      );
      expect(start.selected, {InterestStart.date});
      expect(key('advanced-overdue-rate'), findsOneWidget);
    });

    testWidgets('chọn "Từ hạn trả": ô lãi quá hạn ẨN kèm câu giải thích '
        '(AC-55)', (tester) async {
      await open(tester);

      await tester.tap(find.text('Từ hạn trả'));
      await tester.pump();

      expect(key('advanced-overdue-rate'), findsNothing);
      expect(
        find.textContaining('chính là lãi quá hạn'),
        findsOneWidget,
        reason: 'ẩn ô nhưng vẫn nói vì sao',
      );
    });

    testWidgets('đổi sang "Từ hạn trả" BỎ lãi quá hạn đã gõ, và bản trả về '
        'không còn nó', (tester) async {
      await open(tester);

      await tester.enterText(key('advanced-overdue-rate'), '5');
      await tester.pump();
      await tester.tap(find.text('Từ hạn trả'));
      await tester.pump();
      await done(tester);

      expect(result!.startsFrom, InterestStart.dueDate);
      expect(result!.overdueRateText, isEmpty);
      expect(result!.toTerms()!.overdueRatePpm, isNull);
    });

    testWidgets('quay về "Từ ngày phát sinh": ô lãi quá hạn trở lại, TRỐNG', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(key('advanced-overdue-rate'), '5');
      await tester.pump();
      await tester.tap(find.text('Từ hạn trả'));
      await tester.pump();
      await tester.tap(find.textContaining('Từ ngày'));
      await tester.pump();

      expect(
        tester.widget<TextField>(key('advanced-overdue-rate')).controller!.text,
        isEmpty,
      );
    });

    testWidgets('có hạn trả: nói rõ ngày lãi bắt đầu chạy sau', (tester) async {
      await open(tester, dueDate: '2027-01-01');

      await tester.tap(find.text('Từ hạn trả'));
      await tester.pump();

      expect(find.text('Hạn trả 01/01/2027.'), findsOneWidget);
      expect(find.text(InterestDraft.dueDateRequired), findsNothing);
    });

    testWidgets('THIẾU hạn trả: báo cần hạn trả ngay tại chỗ (AC-57)', (
      tester,
    ) async {
      await open(tester, dueDate: null);

      expect(find.text(InterestDraft.dueDateRequired), findsNothing);

      await tester.tap(find.text('Từ hạn trả'));
      await tester.pump();

      expect(find.text(InterestDraft.dueDateRequired), findsOneWidget);
    });

    testWidgets('mở lại khoản đã "từ hạn trả": đúng mốc, không có ô quá hạn', (
      tester,
    ) async {
      await open(
        tester,
        draft: basic.copyWith(startsFrom: InterestStart.dueDate),
      );

      final start = tester.widget<SegmentedButton<InterestStart>>(
        key('advanced-starts-from'),
      );
      expect(start.selected, {InterestStart.dueDate});
      expect(key('advanced-overdue-rate'), findsNothing);
    });
  });

  group('kết hợp và giao diện', () {
    testWidgets('kép + từ hạn trả cùng lúc trả về đủ cả hai (đếm 2 mục)', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(key('advanced-compound'));
      await tester.pump();
      await tester.tap(key('advanced-compound-agreed'));
      await tester.pump();
      await tester.tap(find.text('Từ hạn trả'));
      await tester.pump();
      await done(tester);

      expect(result!.advancedCount, 2);
      final terms = result!.toTerms()!;
      expect(terms.compound, isTrue);
      expect(terms.startsFrom, InterestStart.dueDate);
    });

    testWidgets('render đủ ở dark mode, kể cả cảnh báo', (tester) async {
      await open(tester, dark: true, draft: basic.copyWith(rateText: '1'));

      await tester.tap(key('advanced-compound'));
      await tester.pump();
      await tester.enterText(key('advanced-overdue-rate'), '2');
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('không đòi được theo luật'), findsWidgets);
      expect(find.textContaining('Lãi quá hạn 2%/tháng'), findsOneWidget);
    });

    testWidgets('màn hẹp không tràn (360 dp)', (tester) async {
      await open(tester);
      tester.view.physicalSize = const Size(360, 2400);
      await tester.pump();

      await tester.tap(key('advanced-compound'));
      await tester.pump();
      await tester.tap(find.text('Từ hạn trả'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
