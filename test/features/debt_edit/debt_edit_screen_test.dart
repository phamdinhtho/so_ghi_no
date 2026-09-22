import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/features/debt_edit/debt_edit_screen.dart';
import 'package:so_ghi_no/features/debt_edit/widgets/direction_lock_notice.dart';
import 'package:so_ghi_no/features/debt_entry/widgets/amount_field.dart';
import 'package:so_ghi_no/features/debt_entry/widgets/direction_picker.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

class MockContactRepository extends Mock implements ContactRepository {}

/// Pins "hôm nay" so the status badge does not depend on the calendar.
///
/// Without this the fixture's `dueDate: '2026-09-01'` is read against the real
/// clock, so `nêu số đã trả và còn lại đang lưu` passed for a year and then
/// started failing on 2026-08-25 — the day "sắp tới hạn" began outranking
/// "trả một phần" (`BR-38`) — with nothing in the diff to explain it. Every
/// other test in this file is date-independent; this one only needs a today
/// that is neither near the due date nor past it.
class _FixedDate extends CurrentDateNotifier {
  @override
  DateTime build() => DateTime(2026, 8, 10);
}

/// `DebtEditScreen` end to end against the real `AppTheme` — `MoneyText` reads
/// `AppSemanticColors` off a `ThemeExtension`, so a bare `MaterialApp()` throws
/// before anything is asserted.
///
/// The three repositories are mocked rather than the providers overridden: the
/// point of most of these tests is what does or does **not** reach
/// `DebtRepository.update`, and overriding `debtsProvider` would remove the very
/// path under test.
///
/// The screen is **pushed**, because two behaviours are about leaving it: the pop
/// after a save, and the pop after a delete.
void main() {
  late MockDebtRepository debts;
  late MockPaymentRepository payments;
  late MockContactRepository contacts;

  const anhTuan = Contact(id: 1, name: 'Anh Tuấn', colorIndex: 2, createdAt: 0);

  /// Gốc 1.000.000, phải thu, có hạn trả.
  const lentDebt = Debt(
    id: 7,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 1000000,
    date: '2026-08-01',
    dueDate: '2026-09-01',
    note: 'tiền vật liệu',
    createdAt: 1234,
  );

  /// 4 lần trả × 200.000 = đã trả 800.000. Ngày trả **sau** ngày phát sinh, nên
  /// mặc định không có cảnh báo thứ tự thời gian nào.
  const fourPayments = [
    Payment(id: 1, debtId: 7, amount: 200000, date: '2026-08-05', createdAt: 0),
    Payment(id: 2, debtId: 7, amount: 200000, date: '2026-08-06', createdAt: 0),
    Payment(id: 3, debtId: 7, amount: 200000, date: '2026-08-07', createdAt: 0),
    Payment(id: 4, debtId: 7, amount: 200000, date: '2026-08-08', createdAt: 0),
    // Lần trả của khoản nợ KHÁC — không được đếm vào bất kỳ con số nào ở đây.
    Payment(
      id: 9,
      debtId: 99,
      amount: 500000,
      date: '2026-08-09',
      createdAt: 0,
    ),
  ];

  setUpAll(() {
    registerFallbackValue(lentDebt);
  });

  setUp(() {
    debts = MockDebtRepository();
    payments = MockPaymentRepository();
    contacts = MockContactRepository();
    when(() => debts.getAll()).thenAnswer((_) async => const [lentDebt]);
    when(() => payments.getAll()).thenAnswer((_) async => fourPayments);
    when(() => contacts.getAll()).thenAnswer((_) async => const [anhTuan]);
    when(() => debts.update(any())).thenAnswer((_) async {});
    when(() => debts.delete(any())).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, {bool dark = false}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          debtRepositoryProvider.overrideWithValue(debts),
          paymentRepositoryProvider.overrideWithValue(payments),
          contactRepositoryProvider.overrideWithValue(contacts),
          // Keeps the currency symbol off sqflite; MoneyText is a
          // ConsumerWidget only for this.
          currencySymbolProvider.overrideWithValue('đ'),
          currentDateProvider.overrideWith(_FixedDate.new),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const DebtEditScreen(debtId: 7),
                  ),
                ),
                child: const Text('mở form sửa'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở form sửa'));
    await tester.pumpAndSettle();
  }

  /// The amount field — the note field is also a `TextField`, so this is never
  /// addressed by index.
  Finder amountField() => find.byType(AmountField);

  Future<void> enterAmount(WidgetTester tester, String digits) async {
    await tester.enterText(amountField(), digits);
    await tester.pumpAndSettle();
  }

  /// Taps the AppBar action. The bottom "Lưu thay đổi" button is a separate
  /// string on purpose, so neither finder is ambiguous.
  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
  }

  void verifyNeverUpdated() => verifyNever(() => debts.update(any()));

  Debt capturedUpdate() =>
      verify(() => debts.update(captureAny())).captured.single as Debt;

  /// `AppToast` removes its overlay entry on a delayed timer. Let it fire before
  /// the test ends or the framework fails on a pending timer.
  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  group('mở form — REQ-1', () {
    testWidgets('điền sẵn cả 4 trường sửa được', (tester) async {
      await pump(tester);
      // Ô Ghi chú nằm dưới thẻ Lãi suất nên ngoài khung nhìn 800x600 của test.
      await tester.scrollUntilVisible(
        find.text('tiền vật liệu'),
        200,
        // Mỗi TextField cũng chứa một Scrollable: chỉ đích danh của ListView.
        scrollable: find.byType(Scrollable).first,
      );

      // Số gốc đã nhóm nghìn như sau khi gõ, không phải "1000000".
      expect(find.text('1.000.000'), findsOneWidget);
      expect(find.text('tiền vật liệu'), findsOneWidget);
      expect(find.text('01/08/2026'), findsOneWidget);
      expect(find.text('01/09/2026'), findsOneWidget);
      expect(find.text('Không có hạn'), findsNothing);
    });

    testWidgets('nêu số đã trả và còn lại đang lưu, chỉ của khoản này', (
      tester,
    ) async {
      await pump(tester);

      // 800.000 chứ không phải 1.300.000: lần trả của khoản nợ khác không được
      // cộng vào (BR-03 / lọc theo debtId).
      expect(
        find.text('Đã trả ${money('800.000')} · còn lại ${money('200.000')}'),
        findsOneWidget,
      );
      expect(find.text('trả một phần'), findsOneWidget);
    });
  });

  group('chiều nợ bất biến — REQ-1.1, AC-DEBT-02-02', () {
    testWidgets('không có bộ chọn chiều nợ nào trên form sửa (BR-10)', (
      tester,
    ) async {
      await pump(tester);

      // Không phải một DirectionPicker bị vô hiệu hoá — không có nó ở đây.
      expect(find.byType(DirectionPicker), findsNothing);
      expect(find.byType(DirectionLockNotice), findsOneWidget);
    });

    testWidgets('chiều nợ hiện bằng CHỮ, không chỉ bằng màu (Rule 4)', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Tôi cho vay — phải thu'), findsOneWidget);
    });

    testWidgets('nói rõ cách chữa VÀ có đường đi tới đó (AF-02)', (
      tester,
    ) async {
      await pump(tester);

      // Một ô xám không lời giải thích là ngõ cụt — AF-02 cấm đúng điều đó.
      expect(
        find.textContaining('xoá khoản này rồi ghi lại đúng chiều'),
        findsOneWidget,
      );
      expect(find.text('Xoá và ghi lại đúng chiều'), findsOneWidget);
    });

    testWidgets('đường chữa chiều nợ vẫn phải xác nhận, nêu rõ 4 lần trả', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text('Xoá và ghi lại đúng chiều'));
      await tester.pumpAndSettle();

      expect(find.text('Xoá khoản nợ và 4 lần trả?'), findsOneWidget);
      expect(find.textContaining('ghi lại đúng chiều'), findsWidgets);
      // Chưa xoá gì trước khi người dùng xác nhận.
      verifyNever(() => debts.delete(any()));
    });
  });

  group('gốc ≤ 0 bị từ chối — REQ-3, AC-DEBT-02-04', () {
    testWidgets('báo lỗi ngay tại ô nhập và KHÔNG gọi update', (tester) async {
      await pump(tester);
      await enterAmount(tester, '0');

      expect(find.text('Số tiền phải lớn hơn 0'), findsOneWidget);

      await tapSave(tester);

      expect(find.text('Số tiền phải lớn hơn 0'), findsOneWidget);
      verifyNeverUpdated();
    });

    testWidgets('câu chữ chỉ sang hành động XOÁ, không đề nghị hạ về 0', (
      tester,
    ) async {
      await pump(tester);
      await enterAmount(tester, '0');

      // Một khoản 0 đồng là rác và vẫn hiện trong mọi danh sách (EC-02).
      expect(
        find.textContaining('Muốn bỏ khoản này thì xoá nó'),
        findsOneWidget,
      );
      expect(find.text('Xoá khoản nợ này'), findsOneWidget);
    });

    testWidgets('ô rỗng cũng bị từ chối, không tự ghi 0', (tester) async {
      await pump(tester);
      await enterAmount(tester, '');
      await tapSave(tester);

      expect(find.text('Nhập số tiền'), findsOneWidget);
      verifyNeverUpdated();
    });
  });

  group('hạ gốc dưới tổng đã trả — REQ-4, AC-DEBT-02-03', () {
    testWidgets('cảnh báo TRƯỚC khi ghi, nêu số còn lại ÂM (BR-15)', (
      tester,
    ) async {
      await pump(tester);
      await enterAmount(tester, '500000');
      await tapSave(tester);

      expect(find.text('Kiểm tra lại trước khi lưu'), findsOneWidget);
      // −300.000 đ, không phải 0 đ: kẹp về 0 là làm mất tiền của người dùng.
      expect(
        find.textContaining('số còn lại sẽ là ${minusMoney('300.000')}'),
        findsOneWidget,
      );
      expect(find.textContaining('trả dư ${money('300.000')}'), findsOneWidget);
      // Gợi ý rằng có thể họ đang muốn sửa một lần trả (EC-01).
      expect(find.textContaining('sửa một lần trả'), findsOneWidget);
      verifyNeverUpdated();
    });

    testWidgets(
      '"Vẫn lưu" thì ghi đúng gốc mới, giữ nguyên 4 trường bất biến',
      (tester) async {
        await pump(tester);
        await enterAmount(tester, '500000');
        await tapSave(tester);
        await tester.tap(find.text('Vẫn lưu'));
        await tester.pumpAndSettle();

        final saved = capturedUpdate();
        expect(saved.principal, 500000);
        // REQ-2 — id / đối tác / chiều nợ / createdAt không đổi.
        expect(saved.id, 7);
        expect(saved.contactId, 1);
        expect(saved.direction, DebtDirection.lend);
        expect(saved.createdAt, 1234);
        await drainToast(tester);
      },
    );

    testWidgets('"Xem lại" thì không ghi gì và giữ nguyên số vừa gõ', (
      tester,
    ) async {
      await pump(tester);
      await enterAmount(tester, '500000');
      await tapSave(tester);
      await tester.tap(find.text('Xem lại'));
      await tester.pumpAndSettle();

      verifyNeverUpdated();
      expect(find.text('500.000'), findsOneWidget);
    });

    testWidgets('gốc mới ĐÚNG BẰNG tổng đã trả thì KHÔNG cảnh báo', (
      tester,
    ) async {
      await pump(tester);
      await enterAmount(tester, '800000');
      await tapSave(tester);

      // Còn lại đúng 0 → đã tất toán. Hợp lệ và phổ biến, cảnh báo ở đây chỉ
      // dạy người dùng bấm qua.
      expect(find.text('Kiểm tra lại trước khi lưu'), findsNothing);
      expect(capturedUpdate().principal, 800000);
      await drainToast(tester);
    });

    testWidgets('tăng gốc thì lưu thẳng, không cảnh báo (AC-DEBT-02-08)', (
      tester,
    ) async {
      await pump(tester);
      await enterAmount(tester, '2000000');
      await tapSave(tester);

      expect(find.text('Kiểm tra lại trước khi lưu'), findsNothing);
      expect(capturedUpdate().principal, 2000000);
      await drainToast(tester);
    });
  });

  group('hạn trả — REQ-5, AC-DEBT-02-05', () {
    testWidgets('xoá hạn trả rồi lưu thì ghi dueDate null (BR-11)', (
      tester,
    ) async {
      await pump(tester);

      final clear = find.byTooltip('Bỏ hạn trả');
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pumpAndSettle();

      expect(find.text('Không có hạn'), findsOneWidget);

      await tapSave(tester);

      // null, không phải một ngày mặc định — "không có hạn" không thể quá hạn.
      expect(capturedUpdate().dueDate, isNull);
      await drainToast(tester);
    });
  });

  group('xoá khoản nợ — REQ-6', () {
    testWidgets('xác nhận nêu 4 lần trả rồi xoá và ra khỏi màn hình', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.byTooltip('Xoá khoản nợ'));
      await tester.pumpAndSettle();

      expect(find.text('Xoá khoản nợ và 4 lần trả?'), findsOneWidget);
      expect(find.textContaining(money('800.000')), findsWidgets);

      await tester.tap(find.text('Xoá'));
      await tester.pumpAndSettle();

      verify(() => debts.delete(7)).called(1);
      // REQ-6.4 — không hiện tiếp chi tiết của một khoản không còn tồn tại, và
      // KHÔNG hiện thông báo "đã bị xoá" của EC-07 trên đường ra.
      expect(find.byType(DebtEditScreen), findsNothing);
      expect(find.text('Khoản nợ này đã bị xoá'), findsNothing);
      await drainToast(tester);
    });

    testWidgets('"Huỷ" thì không xoá gì', (tester) async {
      await pump(tester);

      await tester.tap(find.byTooltip('Xoá khoản nợ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();

      verifyNever(() => debts.delete(any()));
      expect(find.byType(DebtEditScreen), findsOneWidget);
    });
  });

  group('khoản nợ không còn tồn tại — REQ-8, AC-DEBT-02-11', () {
    testWidgets('báo đã bị xoá, không hiện form trống', (tester) async {
      when(() => debts.getAll()).thenAnswer((_) async => const <Debt>[]);
      await pump(tester);

      expect(find.text('Khoản nợ này đã bị xoá'), findsOneWidget);
      // Form trống mời người dùng ghi lại một khoản nợ đã bị xoá — EC-07 cấm.
      expect(amountField(), findsNothing);
      expect(find.text('Lưu'), findsNothing);
      verifyNeverUpdated();
    });

    testWidgets('đối tác bị xoá cũng dẫn tới cùng trạng thái đó', (
      tester,
    ) async {
      when(() => contacts.getAll()).thenAnswer((_) async => const <Contact>[]);
      await pump(tester);

      expect(find.text('Khoản nợ này đã bị xoá'), findsOneWidget);
      verifyNeverUpdated();
    });
  });

  group('lưu thất bại — REQ-10', () {
    testWidgets('hiện lỗi, KHÔNG đóng form, giữ nguyên dữ liệu đã điền', (
      tester,
    ) async {
      when(() => debts.update(any())).thenThrow(Exception('ổ đĩa đầy'));
      await pump(tester);
      await enterAmount(tester, '2000000');
      await tapSave(tester);

      expect(find.textContaining('Không lưu được'), findsOneWidget);
      expect(find.byType(DebtEditScreen), findsOneWidget);
      expect(find.text('2.000.000'), findsOneWidget);
      await drainToast(tester);
    });
  });

  group('dark mode', () {
    testWidgets('render được, chiều nợ và tiền vẫn đọc được bằng chữ', (
      tester,
    ) async {
      await pump(tester, dark: true);

      expect(find.text('Tôi cho vay — phải thu'), findsOneWidget);
      expect(find.text(plusMoney('1.000.000')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
