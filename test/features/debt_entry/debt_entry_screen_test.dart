import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/features/debt_entry/debt_entry_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';
import 'package:so_ghi_no/core/theme/app_icons.dart';

class MockDebtRepository extends Mock implements DebtRepository {}

class MockContactRepository extends Mock implements ContactRepository {}

/// `DebtEntryScreen` end to end, against the real `AppTheme` — `MoneyText`
/// reads `AppSemanticColors` off a `ThemeExtension`, so a bare `MaterialApp()`
/// throws before anything is asserted.
///
/// The screen is **pushed** rather than used as `home`, because two of the
/// behaviours under test are about leaving it: `PopScope`'s discard prompt and
/// the pop after a successful save.
void main() {
  late MockDebtRepository debts;
  late MockContactRepository contacts;

  const anhTuan = Contact(
    id: 1,
    name: 'Anh Tuấn',
    phone: '0900000000',
    colorIndex: 2,
    createdAt: 0,
  );

  const savedDebt = Debt(
    id: 1,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-22',
    createdAt: 0,
  );

  setUpAll(() {
    registerFallbackValue(DebtDirection.lend);
  });

  setUp(() {
    debts = MockDebtRepository();
    contacts = MockContactRepository();
    when(() => debts.getAll()).thenAnswer((_) async => const <Debt>[]);
    when(() => contacts.getAll()).thenAnswer((_) async => [anhTuan]);
  });

  void stubCreate() {
    when(
      () => debts.create(
        contactId: any(named: 'contactId'),
        direction: any(named: 'direction'),
        principal: any(named: 'principal'),
        date: any(named: 'date'),
        dueDate: any(named: 'dueDate'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async => savedDebt);
  }

  void verifyNeverCreated() {
    verifyNever(
      () => debts.create(
        contactId: any(named: 'contactId'),
        direction: any(named: 'direction'),
        principal: any(named: 'principal'),
        date: any(named: 'date'),
        dueDate: any(named: 'dueDate'),
        note: any(named: 'note'),
      ),
    );
  }

  Future<void> pump(WidgetTester tester, {bool dark = false}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          debtRepositoryProvider.overrideWithValue(debts),
          contactRepositoryProvider.overrideWithValue(contacts),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DebtEntryScreen()),
                ),
                child: const Text('mở form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở form'));
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(DebtEntryScreen)));

  Future<void> pickAnhTuan(WidgetTester tester) async {
    await tester.tap(find.text('Chưa chọn đối tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anh Tuấn'));
    await tester.pumpAndSettle();
  }

  Future<void> enterAmount(WidgetTester tester, String digits) async {
    await tester.enterText(find.byType(TextField).first, digits);
    await tester.pumpAndSettle();
  }

  /// Sets the due date to the 1st of **last** month.
  ///
  /// Deliberately relative, not a fixed date: the debt date defaults to today,
  /// so any hard-coded due date would flip between "before" and "after" it
  /// depending on the day the suite runs.
  Future<void> pickDueDateBeforeToday(WidgetTester tester) async {
    await tester.tap(find.text('Không có hạn'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  /// Taps the save action in the AppBar.
  ///
  /// The AppBar button, not the one at the bottom of the form: at the 800x600
  /// test surface the bottom button sits below the fold, and once a validation
  /// error or the due-date warning adds a line it is no longer even built. Both
  /// buttons call the same `_submit`; one test below scrolls down and taps the
  /// other one to prove that.
  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
  }

  /// AppToast removes its overlay entry on a delayed timer. Let it fire before
  /// the test ends, or the framework fails on a pending timer after teardown.
  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  group('mở form — REQ-1, REQ-1.1', () {
    testWidgets('không có chiều nợ nào được chọn sẵn (AC-DEBT-01-03)', (
      tester,
    ) async {
      await pump(tester);

      final picker = tester.widget<SegmentedButton<DebtDirection>>(
        find.byType(SegmentedButton<DebtDirection>),
      );
      // Rỗng, không phải `{lend}`: một giá trị mặc định làm sai dấu toàn bộ số
      // dư của người đó mà không ai bấm gì cả.
      expect(picker.selected, isEmpty);
      expect(picker.emptySelectionAllowed, isTrue);
    });

    testWidgets('cả hai nhãn CHỮ đều có, không chỉ màu/icon (REQ-1.1)', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Tôi cho vay'), findsOneWidget);
      expect(find.text('Tôi đi vay'), findsOneWidget);
      // Chiều nợ là trường đầu tiên của form.
      expect(find.text('Chiều nợ *'), findsOneWidget);
    });

    testWidgets(
      'hạn trả khởi tạo là "Không có hạn", không phải một ngày (REQ-8)',
      (tester) async {
        await pump(tester);
        expect(find.text('Không có hạn'), findsOneWidget);
      },
    );
  });

  group('chưa chọn chiều nợ — AC-DEBT-01-03, REQ-4', () {
    testWidgets('bấm lưu: hiện lỗi tại bộ chọn chiều và KHÔNG ghi gì', (
      tester,
    ) async {
      stubCreate();
      await pump(tester);
      await pickAnhTuan(tester);
      await enterAmount(tester, '1000000');

      await tapSave(tester);

      expect(find.text('Chọn chiều nợ trước'), findsOneWidget);
      // Không suy luận chiều từ đối tác, số dư cũ hay khoản gần nhất (`EC-01`).
      verifyNeverCreated();
    });

    testWidgets('chọn chiều xong thì lỗi biến mất', (tester) async {
      stubCreate();
      await pump(tester);
      await tapSave(tester);
      expect(find.text('Chọn chiều nợ trước'), findsOneWidget);

      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();

      expect(find.text('Chọn chiều nợ trước'), findsNothing);
      expect(find.text('Họ nợ mình — phải thu'), findsOneWidget);
    });
  });

  group('số tiền — REQ-5, REQ-6', () {
    testWidgets('gõ 1000000 -> hiện 1.000.000 ngay trên ô nhập', (
      tester,
    ) async {
      await pump(tester);
      await enterAmount(tester, '1000000');

      expect(find.text('1.000.000'), findsOneWidget);
    });

    testWidgets('0 -> lỗi ngay khi gõ, không đợi bấm lưu (EC-02)', (
      tester,
    ) async {
      stubCreate();
      await pump(tester);
      await enterAmount(tester, '0');

      expect(find.text('Số tiền phải lớn hơn 0'), findsOneWidget);

      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await tapSave(tester);

      verifyNeverCreated();
    });

    testWidgets('dấu trừ và dấu thập phân không nhập được (REQ-6.1)', (
      tester,
    ) async {
      await pump(tester);
      await enterAmount(tester, '-1500,50');

      // digitsOnly đã lọc trước khi tới đâu cả — "số âm" không phải giá trị
      // người dùng gõ ra được.
      expect(find.text('150.050'), findsOneWidget);
    });
  });

  group('lưu thành công — REQ-2, REQ-14', () {
    testWidgets('lend + 1.000.000 -> add đúng một lần rồi đóng form', (
      tester,
    ) async {
      stubCreate();
      await pump(tester);
      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await enterAmount(tester, '1000000');

      await tapSave(tester);

      verify(
        () => debts.create(
          contactId: 1,
          direction: DebtDirection.lend,
          principal: 1000000,
          date: any(named: 'date'),
          // Không hạn thì đúng là `null`, không phải hôm nay (`BR-11`).
          dueDate: null,
          note: null,
        ),
      ).called(1);

      // Form đóng lại, và `PopScope` không chặn cái pop đó dù form đang "dirty".
      expect(find.byType(DebtEntryScreen), findsNothing);
      expect(find.textContaining('Đã ghi khoản nợ'), findsOneWidget);
      await drainToast(tester);
    });

    testWidgets('nút lưu ở cuối form cũng lưu được, và luôn enabled', (
      tester,
    ) async {
      stubCreate();
      await pump(tester);
      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await enterAmount(tester, '1000000');

      // Dragged rather than `scrollUntilVisible`: the form has more than one
      // Scrollable in its tree, so that helper can't decide which to scroll.
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();

      // Không bao giờ disabled: một nút xám không nói được là thiếu chiều nợ
      // (`AC-DEBT-01-03`).
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Lưu khoản nợ'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(button.onPressed, isNotNull);

      await tester.tap(find.text('Lưu khoản nợ'));
      await tester.pumpAndSettle();

      verify(
        () => debts.create(
          contactId: 1,
          direction: DebtDirection.lend,
          principal: 1000000,
          date: any(named: 'date'),
          dueDate: null,
          note: null,
        ),
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('borrow đi đúng chiều, không lẫn sang lend (REQ-3)', (
      tester,
    ) async {
      stubCreate();
      await pump(tester);
      await tester.tap(find.text('Tôi đi vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await enterAmount(tester, '400000');

      await tapSave(tester);

      verify(
        () => debts.create(
          contactId: 1,
          direction: DebtDirection.borrow,
          principal: 400000,
          date: any(named: 'date'),
          dueDate: null,
          note: null,
        ),
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('ghi thất bại: GIỮ form và mọi thứ đã điền (Rule 9)', (
      tester,
    ) async {
      when(
        () => debts.create(
          contactId: any(named: 'contactId'),
          direction: any(named: 'direction'),
          principal: any(named: 'principal'),
          date: any(named: 'date'),
          dueDate: any(named: 'dueDate'),
          note: any(named: 'note'),
        ),
      ).thenThrow(Exception('disk full'));

      await pump(tester);
      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await enterAmount(tester, '1000000');

      await tapSave(tester);

      expect(find.byType(DebtEntryScreen), findsOneWidget);
      expect(find.textContaining('Không lưu được'), findsOneWidget);
      expect(find.text('1.000.000'), findsOneWidget);
      expect(find.text('Anh Tuấn'), findsOneWidget);
      await drainToast(tester);
    });
  });

  group('hạn trả trước ngày phát sinh — AC-DEBT-01-08, REQ-9', () {
    testWidgets('cảnh báo hiện NGAY trên form, không đợi bấm lưu', (
      tester,
    ) async {
      await pump(tester);
      await pickDueDateBeforeToday(tester);

      expect(
        find.textContaining('Hạn trả trước ngày phát sinh'),
        findsOneWidget,
      );
    });

    testWidgets('bấm lưu -> dialog; "Vẫn lưu" thì vẫn ghi đúng hai ngày', (
      tester,
    ) async {
      stubCreate();
      await pump(tester);
      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await enterAmount(tester, '1000000');
      await pickDueDateBeforeToday(tester);

      await tapSave(tester);

      expect(find.text('Vẫn lưu'), findsOneWidget);
      expect(find.text('Sửa lại'), findsOneWidget);
      verifyNeverCreated();

      await tester.tap(find.text('Vẫn lưu'));
      await tester.pumpAndSettle();

      // Không tự sửa hai ngày, không chặn cứng: lưu đúng những gì đã nhập.
      final call = verify(
        () => debts.create(
          contactId: 1,
          direction: DebtDirection.lend,
          principal: 1000000,
          date: captureAny(named: 'date'),
          dueDate: captureAny(named: 'dueDate'),
          note: null,
        ),
      )..called(1);
      final date = call.captured[0] as String;
      final dueDate = call.captured[1] as String?;
      expect(dueDate, isNotNull);
      expect(dueDate!.compareTo(date) < 0, isTrue);
      await drainToast(tester);
    });

    testWidgets('"Sửa lại" thì không ghi gì và form vẫn còn', (tester) async {
      stubCreate();
      await pump(tester);
      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await enterAmount(tester, '1000000');
      await pickDueDateBeforeToday(tester);

      await tapSave(tester);
      await tester.tap(find.text('Sửa lại'));
      await tester.pumpAndSettle();

      verifyNeverCreated();
      expect(find.byType(DebtEntryScreen), findsOneWidget);
      expect(find.text('1.000.000'), findsOneWidget);
    });

    testWidgets(
      'xoá hạn trả về "Không có hạn" mà không phải bỏ cả form (REQ-8.1)',
      (tester) async {
        await pump(tester);
        await enterAmount(tester, '1000000');
        await pickDueDateBeforeToday(tester);
        expect(find.text('Không có hạn'), findsNothing);

        await tester.tap(find.byIcon(AppIcons.clear));
        await tester.pumpAndSettle();

        expect(find.text('Không có hạn'), findsOneWidget);
        expect(
          find.textContaining('Hạn trả trước ngày phát sinh'),
          findsNothing,
        );
        // Mọi thứ khác còn nguyên.
        expect(find.text('1.000.000'), findsOneWidget);
      },
    );
  });

  group('đối tác bị xoá lúc form đang mở — EC-07, REQ-12', () {
    testWidgets('báo lỗi, bỏ trống RIÊNG trường đối tác, giữ nguyên số tiền', (
      tester,
    ) async {
      stubCreate();
      await pump(tester);
      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await enterAmount(tester, '1000000');

      // Đối tác bị xoá ở màn hình khác: sổ danh bạ nạp lại và không còn ai.
      when(() => contacts.getAll()).thenAnswer((_) async => const <Contact>[]);
      containerOf(tester).invalidate(contactsProvider);

      await tapSave(tester);

      expect(find.text('Đối tác không còn trong sổ, chọn lại'), findsOneWidget);
      expect(find.text('Chưa chọn đối tác'), findsOneWidget);
      // Không xoá trắng form: người dùng không làm gì sai cả.
      expect(find.text('1.000.000'), findsOneWidget);
      expect(find.text('Họ nợ mình — phải thu'), findsOneWidget);
      verifyNeverCreated();
    });
  });

  group('thoát khi form điền dở — EC-06, REQ-13', () {
    testWidgets('form trống thì thoát ngay, không hỏi gì', (tester) async {
      await pump(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(DebtEntryScreen), findsNothing);
    });

    testWidgets('form đã điền: hỏi xác nhận, nêu rõ số tiền và đối tác', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.text('Tôi cho vay'));
      await tester.pumpAndSettle();
      await pickAnhTuan(tester);
      await enterAmount(tester, '1000000');

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Bỏ khoản nợ đang ghi?'), findsOneWidget);
      // Nêu CÁI GÌ sẽ mất, không phải "Bạn có chắc không?" (Rule 10). Số tiền
      // dựng bằng helper — nbsp trước `đ` trông y hệt khoảng trắng thường.
      expect(find.text(plusMoney('1.000.000')), findsOneWidget);
      expect(
        find.textContaining('cho Anh Tuấn sẽ không được lưu'),
        findsOneWidget,
      );

      // Mặc định an toàn: tiếp tục điền.
      await tester.tap(find.text('Tiếp tục điền'));
      await tester.pumpAndSettle();

      expect(find.byType(DebtEntryScreen), findsOneWidget);
      expect(find.text('1.000.000'), findsOneWidget);
    });

    testWidgets('chọn "Bỏ" thì thoát và không ghi bản nháp nào', (
      tester,
    ) async {
      stubCreate();
      await pump(tester);
      await enterAmount(tester, '1000000');

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bỏ'));
      await tester.pumpAndSettle();

      expect(find.byType(DebtEntryScreen), findsNothing);
      verifyNeverCreated();
    });
  });

  group('giao diện tối', () {
    testWidgets('render được ở dark mode, và chiều nợ vẫn đọc được bằng chữ', (
      tester,
    ) async {
      await pump(tester, dark: true);
      await tester.tap(find.text('Tôi đi vay'));
      await tester.pumpAndSettle();
      await enterAmount(tester, '1000000');

      expect(tester.takeException(), isNull);
      // Các màu semantic lệch tông theo theme, nên một form đúng ở light vẫn có
      // thể ném ở dark (MoneyText đọc ThemeExtension).
      expect(find.text('Mình nợ họ — phải trả'), findsOneWidget);
      expect(find.text('1.000.000'), findsOneWidget);
    });
  });
}
