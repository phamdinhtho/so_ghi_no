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
import 'package:so_ghi_no/features/contact_ledger/debt_detail_screen.dart';
import 'package:so_ghi_no/features/payment_entry/payment_form_sheet.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);

  final DateTime _value;

  @override
  DateTime build() => _value;
}

void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  const anhNam = Contact(id: 1, name: 'Anh Nam', colorIndex: 0, createdAt: 0);

  setUpAll(() {
    // Needed before `any()` can stand in for a `DebtDirection` anywhere in this
    // file. Omitting it throws *and* leaves the matcher registered for the next
    // test, so one omission fails two tests.
    registerFallbackValue(DebtDirection.lend);
  });

  Debt debt({
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String date = '2026-08-01',
    String? dueDate,
  }) => Debt(
    id: 1,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: date,
    dueDate: dueDate,
    createdAt: 0,
  );

  Payment payment({
    required int id,
    required int amount,
    String date = '2026-08-10',
    String? note,
  }) => Payment(
    id: id,
    debtId: 1,
    amount: amount,
    date: date,
    note: note,
    createdAt: 0,
  );

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
  });

  /// Pumps the sheet as the body of a screen.
  ///
  /// The real `AppTheme` is required, not cosmetic: `MoneyText` reads
  /// `AppSemanticColors` off a `ThemeExtension`, so a bare `MaterialApp()`
  /// throws. `ProviderScope` is required for the same widget's currency symbol.
  Future<void> pumpSheet(
    WidgetTester tester, {
    List<Debt> debts = const [],
    List<Payment> payments = const [],
    DateTime? today,
    bool dark = false,
  }) async {
    when(() => contactRepo.getAll()).thenAnswer((_) async => const [anhNam]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactRepositoryProvider.overrideWithValue(contactRepo),
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
          currentDateProvider.overrideWith(
            () => _FixedDate(today ?? DateTime(2026, 8, 22)),
          ),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const Scaffold(body: PaymentFormSheet(debtId: 1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String amountText(WidgetTester tester) {
    final field = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Số tiền *'),
    );
    return field.controller!.text;
  }

  Finder amountFieldFinder() => find.widgetWithText(TextField, 'Số tiền *');

  /// `AppToast` removes its overlay entry on a delayed timer. Let it fire before
  /// the test ends or the framework fails on a pending timer.
  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  group('điền sẵn số còn lại — AC-PAY-01-08, REQ-2', () {
    testWidgets('ô số tiền mở ra ĐÚNG bằng số còn lại, đã nhóm hàng nghìn', (
      tester,
    ) async {
      // Gốc 1.000.000, đã trả 400.000 + 150.000 = 550.000 -> còn lại 450.000.
      // Hai lần trả nhỏ, cố ý: một lần trả 550.000 sẽ in ra cùng chuỗi với
      // dòng "Đã trả" của header và biến `findsOneWidget` thành sai lệch.
      await pumpSheet(
        tester,
        debts: [debt()],
        payments: [
          payment(id: 2, amount: 400000),
          payment(id: 1, amount: 150000),
        ],
      );

      expect(amountText(tester), '450.000');
      // Ba con số của REQ-1 đều có mặt, và chiều nợ đọc được bằng chữ chứ không
      // chỉ bằng màu (Rule 4).
      expect(find.text(plusMoney('1.000.000')), findsOneWidget); // gốc
      expect(
        find.text(money('550.000')),
        findsOneWidget,
      ); // đã trả (trung tính)
      expect(find.text(plusMoney('450.000')), findsOneWidget); // còn lại
      expect(find.text('phải thu'), findsOneWidget);
    });

    testWidgets('vẫn SỬA ĐƯỢC — nó chỉ là giá trị mặc định', (tester) async {
      await pumpSheet(
        tester,
        debts: [debt()],
        payments: [payment(id: 1, amount: 550000)],
      );

      await tester.enterText(amountFieldFinder(), '600000');
      await tester.pump();

      expect(amountText(tester), '600.000');
    });
  });

  group('khoản đã tất toán — AF-02, AC-PAY-01-09, REQ-2.1', () {
    testWidgets('trả đúng bằng gốc: ô TRỐNG, không phải 0', (tester) async {
      await pumpSheet(
        tester,
        debts: [debt()],
        payments: [payment(id: 1, amount: 1000000)],
      );

      expect(amountText(tester), isEmpty);
      expect(find.text('đã tất toán'), findsOneWidget);
      expect(
        find.textContaining('Khoản này đã tất toán'),
        findsOneWidget,
        reason: 'AF-02: phải nói rõ TRƯỚC KHI cho ghi tiếp',
      );
      // Còn lại đúng 0, và 0 được in ra chứ không để trống (AC-PAY-01-02).
      expect(find.text(money('0')), findsOneWidget);
    });

    testWidgets('đã trả dư: ô trống, và NÊU SỐ DƯ RA', (tester) async {
      await pumpSheet(
        tester,
        debts: [debt()],
        payments: [payment(id: 1, amount: 1200000)],
      );

      expect(amountText(tester), isEmpty);
      // Còn lại là SỐ ÂM ở chỗ nó hiện ra, không bị kẹp về 0 (BR-15, REQ-6.1).
      expect(find.text(minusMoney('200.000')), findsOneWidget);
      expect(
        find.textContaining('đang trả dư ${money('200.000')}'),
        findsOneWidget,
      );
    });
  });

  group('validate ô số tiền — REQ-3, BR-02', () {
    testWidgets('ô trống: lỗi INLINE, không toast, không gọi lưu', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        debts: [debt()],
        payments: [payment(id: 1, amount: 550000)],
      );

      await tester.enterText(amountFieldFinder(), '');
      await tester.tap(find.text('Lưu lần trả'));
      await tester.pumpAndSettle();

      expect(find.text('Nhập số tiền'), findsOneWidget);
      verifyNever(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      );
    });

    testWidgets('gõ 0: lỗi inline riêng, khác câu với ô trống', (tester) async {
      await pumpSheet(
        tester,
        debts: [debt()],
        payments: [payment(id: 1, amount: 550000)],
      );

      await tester.enterText(amountFieldFinder(), '0');
      await tester.pump();

      expect(find.text('Số tiền phải lớn hơn 0'), findsOneWidget);
      expect(find.text('Nhập số tiền'), findsNothing);
    });

    testWidgets('không nhập được dấu trừ hay dấu thập phân (BR-02)', (
      tester,
    ) async {
      await pumpSheet(tester, debts: [debt()]);

      await tester.enterText(amountFieldFinder(), '-12.5');
      await tester.pump();

      // digitsOnly chạy trước: chỉ còn `125`.
      expect(amountText(tester), '125');
    });
  });

  group('cảnh báo trả dư — AC-PAY-01-03, BR-15, REQ-6', () {
    Future<void> openWarning(WidgetTester tester) async {
      // Còn lại 450.000; ghi 650.000 -> dư ra 200.000.
      await pumpSheet(
        tester,
        debts: [debt()],
        payments: [payment(id: 1, amount: 550000)],
      );
      await tester.enterText(amountFieldFinder(), '650000');
      await tester.tap(find.text('Lưu lần trả'));
      await tester.pumpAndSettle();
    }

    testWidgets('cảnh báo nêu ĐÚNG số dư ra và số còn lại âm sau khi ghi', (
      tester,
    ) async {
      await openWarning(tester);

      expect(find.text('Kiểm tra lại trước khi ghi'), findsOneWidget);
      expect(
        find.textContaining('Số tiền vượt số còn lại ${money('200.000')}'),
        findsOneWidget,
      );
      // Con số sau khi ghi, dựng bằng MoneyText: −200.000 đ, KHÔNG phải 0 đ.
      expect(find.text(minusMoney('200.000')), findsOneWidget);
      expect(find.text(money('0')), findsNothing);
    });

    testWidgets('cảnh báo KHÔNG chặn: "Vẫn ghi" thì lưu đúng số đã nhập', (
      tester,
    ) async {
      when(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      ).thenAnswer(
        (_) async => payment(id: 2, amount: 650000, date: '2026-08-22'),
      );

      await openWarning(tester);
      await tester.tap(find.text('Vẫn ghi'));
      await tester.pumpAndSettle();

      verify(
        () => paymentRepo.create(
          debtId: 1,
          amount: 650000,
          date: '2026-08-22',
          note: null,
        ),
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('"Xem lại" giữ nguyên mọi thứ đã gõ, không lưu', (
      tester,
    ) async {
      await openWarning(tester);
      await tester.tap(find.text('Xem lại'));
      await tester.pumpAndSettle();

      expect(amountText(tester), '650.000');
      verifyNever(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      );
    });
  });

  group('lưu được mà KHÔNG cảnh báo', () {
    setUp(() {
      when(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      ).thenAnswer((_) async => payment(id: 9, amount: 1));
    });

    testWidgets('trả một phần — AC-PAY-01-01', (tester) async {
      await pumpSheet(tester, debts: [debt()]);

      await tester.enterText(amountFieldFinder(), '300000');
      await tester.tap(find.text('Lưu lần trả'));
      await tester.pumpAndSettle();

      expect(find.text('Kiểm tra lại trước khi ghi'), findsNothing);
      verify(
        () => paymentRepo.create(
          debtId: 1,
          amount: 300000,
          date: '2026-08-22',
          note: null,
        ),
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('trả ĐÚNG BẰNG số còn lại thì không có cảnh báo nào — EC-01', (
      tester,
    ) async {
      // Gốc 1.000.000, đã trả 700.000: điền sẵn 300.000, giữ nguyên và lưu.
      await pumpSheet(
        tester,
        debts: [debt()],
        payments: [payment(id: 1, amount: 700000)],
      );
      expect(amountText(tester), '300.000');

      await tester.tap(find.text('Lưu lần trả'));
      await tester.pumpAndSettle();

      expect(find.text('Kiểm tra lại trước khi ghi'), findsNothing);
      verify(
        () => paymentRepo.create(
          debtId: 1,
          amount: 300000,
          date: '2026-08-22',
          note: null,
        ),
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('trả MUỘN không bị cảnh báo — BR-16, AC-PAY-01-05', (
      tester,
    ) async {
      // Hạn 05/08, hôm nay 22/08: ngày trả mặc định đã quá hạn.
      await pumpSheet(tester, debts: [debt(dueDate: '2026-08-05')]);

      await tester.tap(find.text('Lưu lần trả'));
      await tester.pumpAndSettle();

      expect(find.text('Kiểm tra lại trước khi ghi'), findsNothing);
      verify(
        () => paymentRepo.create(
          debtId: 1,
          amount: 1000000,
          date: '2026-08-22',
          note: null,
        ),
      ).called(1);
      await drainToast(tester);
    });

    testWidgets('ngày TƯƠNG LAI không bị cảnh báo, tính ngay — EC-05', (
      tester,
    ) async {
      // "Hôm nay" của provider là 20/09, sau ngày phát sinh 01/08: không cảnh
      // báo, và lần trả được ghi với đúng ngày đó.
      await pumpSheet(tester, debts: [debt()], today: DateTime(2026, 9, 20));

      await tester.tap(find.text('Lưu lần trả'));
      await tester.pumpAndSettle();

      expect(find.text('Kiểm tra lại trước khi ghi'), findsNothing);
      verify(
        () => paymentRepo.create(
          debtId: 1,
          amount: 1000000,
          date: '2026-09-20',
          note: null,
        ),
      ).called(1);
      await drainToast(tester);
    });
  });

  testWidgets('ngày trả TRƯỚC ngày phát sinh thì cảnh báo — EC-04', (
    tester,
  ) async {
    // Khoản nợ phát sinh 01/08 nhưng "hôm nay" là 20/07.
    await pumpSheet(tester, debts: [debt()], today: DateTime(2026, 7, 20));

    await tester.tap(find.text('Lưu lần trả'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Ngày trả 20/07/2026 trước ngày phát sinh'),
      findsOneWidget,
    );
    // Cảnh báo, không chặn: nút xác nhận có mặt.
    expect(find.text('Vẫn ghi'), findsOneWidget);
  });

  testWidgets('lưu thất bại: giữ sheet MỞ, báo lỗi bằng toast — REQ-14', (
    tester,
  ) async {
    when(
      () => paymentRepo.create(
        debtId: any(named: 'debtId'),
        amount: any(named: 'amount'),
        date: any(named: 'date'),
        note: any(named: 'note'),
      ),
    ).thenThrow(Exception('FOREIGN KEY constraint failed'));

    await pumpSheet(tester, debts: [debt()]);
    await tester.enterText(amountFieldFinder(), '300000');
    await tester.tap(find.text('Lưu lần trả'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.textContaining('Không ghi được lần trả'),
      findsOneWidget,
      reason: 'AppToast.error, không phải AsyncValue.error (Rule 9)',
    );
    expect(
      amountText(tester),
      '300.000',
      reason: 'đóng form khi lỗi là mất hết những gì người dùng đã gõ',
    );
    await drainToast(tester);
  });

  testWidgets('khoản nợ đã bị xoá: câu chữ riêng, KHÔNG có nút lưu — EC-06', (
    tester,
  ) async {
    // `debtsProvider` không có khoản nào -> debtDetailProvider trả
    // AsyncData(null). Đây là lớp chặn thứ nhất của AC-PAY-01-12.
    await pumpSheet(tester, debts: const []);

    expect(find.text('Khoản nợ này không còn trong sổ'), findsOneWidget);
    expect(find.text('Lưu lần trả'), findsNothing);
    expect(find.text('Đóng'), findsOneWidget);
    // Không dùng lại câu của danh sách rỗng (REQ-11.1).
    expect(find.text('Chưa ghi lần trả nào'), findsNothing);
  });

  testWidgets('DARK MODE: chiều borrow trả dư vẫn hiện đúng dấu', (
    tester,
  ) async {
    await pumpSheet(
      tester,
      dark: true,
      debts: [debt(direction: DebtDirection.borrow)],
      payments: [payment(id: 1, amount: 1200000)],
    );

    // Chiều borrow: gốc là −1.000.000 đ, còn lại lật dấu thành +200.000 đ —
    // mình trả quá thì bây giờ họ nợ mình.
    expect(find.text(minusMoney('1.000.000')), findsOneWidget);
    expect(find.text(plusMoney('200.000')), findsOneWidget);
    expect(find.text('phải thu'), findsOneWidget);
    expect(find.text('đã tất toán'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('điểm mở form trên màn hình Chi tiết khoản nợ — T16', () {
    Future<void> pumpDetail(
      WidgetTester tester, {
      List<Payment> payments = const [],
    }) async {
      when(() => contactRepo.getAll()).thenAnswer((_) async => const [anhNam]);
      when(() => debtRepo.getAll()).thenAnswer((_) async => [debt()]);
      when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            contactRepositoryProvider.overrideWithValue(contactRepo),
            debtRepositoryProvider.overrideWithValue(debtRepo),
            paymentRepositoryProvider.overrideWithValue(paymentRepo),
            currentDateProvider.overrideWith(
              () => _FixedDate(DateTime(2026, 8, 22)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const DebtDetailScreen(debtId: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('nút "Ghi lần trả" mở đúng form ghi lần trả', (tester) async {
      await pumpDetail(tester, payments: [payment(id: 1, amount: 550000)]);

      await tester.tap(find.text('Ghi lần trả'));
      await tester.pumpAndSettle();

      // "Lưu lần trả" chỉ có trong sheet, nên nó là bằng chứng sheet đã mở.
      expect(find.text('Lưu lần trả'), findsOneWidget);
      expect(find.text('Ghi lần trả · Anh Nam'), findsOneWidget);
    });

    testWidgets('trạng thái rỗng có lối đi tới lần trả ĐẦU TIÊN — REQ-11.1', (
      tester,
    ) async {
      await pumpDetail(tester);

      expect(find.text('Chưa có lần trả nào'), findsOneWidget);
      // Nút nằm dưới màn hình 600px của test — cuộn tới trước khi bấm.
      await tester.ensureVisible(find.text('Ghi lần trả đầu tiên'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ghi lần trả đầu tiên'));
      await tester.pumpAndSettle();

      expect(find.text('Lưu lần trả'), findsOneWidget);
      // Trong sheet: danh sách lần trả có câu chữ RIÊNG, khác câu của màn hình.
      expect(find.text('Chưa ghi lần trả nào'), findsOneWidget);
    });
  });
}
