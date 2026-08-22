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
import 'package:so_ghi_no/features/payment_entry/payment_form_sheet.dart';
import 'package:so_ghi_no/features/payment_entry/widgets/debt_balance_header.dart';
import 'package:so_ghi_no/features/payment_entry/widgets/delete_payment_dialog.dart';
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
  setUpAll(() {
    // Before `any()` can stand in for a `DebtDirection`. One omission fails two
    // tests, because the missing fallback leaks into the next one.
    registerFallbackValue(DebtDirection.lend);
  });

  const anhNam = Contact(id: 1, name: 'Anh Nam', colorIndex: 0, createdAt: 0);

  Payment payment({
    int id = 1,
    int amount = 1000000,
    String date = '2026-08-20',
    String? note,
  }) => Payment(
    id: id,
    debtId: 1,
    amount: amount,
    date: date,
    note: note,
    createdAt: 0,
  );

  /// `ProviderScope` + the real `AppTheme`, both mandatory: `MoneyText` is a
  /// `ConsumerWidget` reading `currencySymbolProvider` and it pulls
  /// `AppSemanticColors` off a `ThemeExtension`.
  Future<void> pumpWidgetUnderTest(
    WidgetTester tester,
    Widget child, {
    bool dark = false,
  }) {
    return tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(body: child),
        ),
      ),
    );
  }

  group('DeletePaymentDialog — REQ-12, REQ-12.1, EC-07', () {
    testWidgets('bốn mảnh có mặt đủ khi khoản nợ quay về còn nợ VÀ quá hạn', (
      tester,
    ) async {
      await pumpWidgetUnderTest(
        tester,
        DeletePaymentDialog(
          payment: payment(amount: 1000000, note: 'chuyển khoản'),
          direction: DebtDirection.lend,
          // Xoá lần trả duy nhất -> còn lại về đúng gốc.
          remainingAfter: 1000000,
          backToOwing: true,
          backToOverdue: true,
        ),
      );

      // 1. số tiền của lần trả bị xoá (trung tính) + ngày của nó.
      expect(find.text(money('1.000.000')), findsOneWidget);
      expect(find.textContaining('ngày 20/08/2026'), findsOneWidget);
      expect(find.text('chuyển khoản'), findsOneWidget);
      // 2. số còn lại SẼ THÀNH bao nhiêu.
      expect(find.text('Còn lại sẽ thành'), findsOneWidget);
      expect(find.text(plusMoney('1.000.000')), findsOneWidget);
      // 3. đã tất toán -> còn nợ.
      expect(
        find.textContaining('quay từ đã tất toán về còn nợ'),
        findsOneWidget,
      );
      // 4. quay lại danh sách quá hạn (EC-07).
      expect(
        find.textContaining('xuất hiện lại trong danh sách quá hạn'),
        findsOneWidget,
      );
      // Và không bao giờ là "Bạn có chắc không?" (Rule 10).
      expect(find.textContaining('Bạn có chắc'), findsNothing);
      expect(find.text('Không thể hoàn tác.'), findsOneWidget);
    });

    testWidgets('khoản đang trả một phần: KHÔNG nói tới tất toán/quá hạn', (
      tester,
    ) async {
      await pumpWidgetUnderTest(
        tester,
        DeletePaymentDialog(
          payment: payment(amount: 400000),
          direction: DebtDirection.lend,
          remainingAfter: 1000000,
          backToOwing: false,
          backToOverdue: false,
        ),
      );

      expect(find.textContaining('đã tất toán'), findsNothing);
      expect(find.textContaining('quá hạn'), findsNothing);
      // Nhưng con số vẫn phải có — đó là mảnh không bao giờ được bỏ.
      expect(find.text('Còn lại sẽ thành'), findsOneWidget);
    });

    testWidgets('vẫn TRẢ DƯ sau khi xoá: còn lại là số ÂM, không phải 0', (
      tester,
    ) async {
      await pumpWidgetUnderTest(
        tester,
        DeletePaymentDialog(
          payment: payment(amount: 300000),
          direction: DebtDirection.lend,
          // Gốc 1.000.000, còn lại 1.200.000 đã trả -> −200.000.
          remainingAfter: -200000,
          backToOwing: false,
          backToOverdue: false,
        ),
      );

      expect(find.text(minusMoney('200.000')), findsOneWidget);
      expect(find.text(money('0')), findsNothing);
    });

    testWidgets('DARK MODE: chiều borrow đọc được bằng dấu và chữ', (
      tester,
    ) async {
      await pumpWidgetUnderTest(
        tester,
        DeletePaymentDialog(
          payment: payment(amount: 400000),
          direction: DebtDirection.borrow,
          remainingAfter: 1000000,
          backToOwing: true,
          backToOverdue: false,
        ),
        dark: true,
      );

      // Chiều borrow: còn lại 1.000.000 hiện là −1.000.000 đ, "phải trả".
      expect(find.text(minusMoney('1.000.000')), findsOneWidget);
      expect(find.text('phải trả'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('DebtBalanceHeader — REQ-1, REQ-6.1', () {
    testWidgets('TRẢ DƯ hiện −200.000 đ, KHÔNG phải 0 đ', (tester) async {
      await pumpWidgetUnderTest(
        tester,
        const DebtBalanceHeader(
          principal: 1000000,
          paid: 1200000,
          remaining: -200000,
          overpaidBy: 200000,
          direction: DebtDirection.lend,
          status: DebtStatus.settled,
        ),
      );

      expect(find.text(minusMoney('200.000')), findsOneWidget);
      expect(
        find.text(money('0')),
        findsNothing,
        reason: 'kẹp còn lại về 0 là làm mất tiền của người dùng (BR-15)',
      );
      expect(find.text(plusMoney('1.000.000')), findsOneWidget); // gốc
      expect(find.text(money('1.200.000')), findsOneWidget); // đã trả
      expect(find.text('đã tất toán'), findsOneWidget);
      expect(
        find.textContaining('đang trả dư ${money('200.000')}'),
        findsOneWidget,
      );
    });

    testWidgets('trả ĐÚNG BẰNG gốc: còn lại đúng 0 và badge đã tất toán', (
      tester,
    ) async {
      await pumpWidgetUnderTest(
        tester,
        const DebtBalanceHeader(
          principal: 1000000,
          paid: 1000000,
          remaining: 0,
          overpaidBy: 0,
          direction: DebtDirection.lend,
          status: DebtStatus.settled,
        ),
      );

      expect(find.text(money('0')), findsOneWidget);
      expect(find.text('đã tất toán'), findsOneWidget);
      // AF-02: nói rõ đã tất toán, nhưng không bịa ra một số dư ra bằng 0.
      expect(find.textContaining('Khoản này đã tất toán.'), findsOneWidget);
      expect(find.textContaining('trả dư'), findsNothing);
    });

    testWidgets('còn nợ: không có badge tất toán, chiều nợ có nhãn chữ', (
      tester,
    ) async {
      await pumpWidgetUnderTest(
        tester,
        const DebtBalanceHeader(
          principal: 1000000,
          paid: 550000,
          remaining: 450000,
          overpaidBy: 0,
          direction: DebtDirection.borrow,
          status: DebtStatus.partial,
        ),
      );

      expect(find.text('đã tất toán'), findsNothing);
      expect(find.text(minusMoney('450.000')), findsOneWidget);
      expect(find.text('phải trả'), findsOneWidget);
    });
  });

  group('luồng xoá trong sheet — AC-PAY-01-07, BR-17', () {
    late MockContactRepository contactRepo;
    late MockDebtRepository debtRepo;
    late MockPaymentRepository paymentRepo;

    const theDebt = Debt(
      id: 1,
      contactId: 1,
      direction: DebtDirection.lend,
      principal: 1000000,
      date: '2026-08-01',
      dueDate: '2026-08-05',
      createdAt: 0,
    );

    setUp(() {
      contactRepo = MockContactRepository();
      debtRepo = MockDebtRepository();
      paymentRepo = MockPaymentRepository();
      when(() => contactRepo.getAll()).thenAnswer((_) async => const [anhNam]);
      when(() => debtRepo.getAll()).thenAnswer((_) async => const [theDebt]);
      when(
        () => paymentRepo.getAll(),
      ).thenAnswer((_) async => [payment(amount: 1000000)]);
    });

    Future<void> pumpSheet(WidgetTester tester) async {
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
            home: const Scaffold(body: PaymentFormSheet(debtId: 1)),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openConfirm(WidgetTester tester) async {
      final button = find.byTooltip('Xoá lần trả ngày 20/08/2026');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('nút xoá dẫn tới xác nhận đã tính trước hậu quả', (
      tester,
    ) async {
      await pumpSheet(tester);
      await openConfirm(tester);

      expect(find.text('Xoá lần trả này?'), findsOneWidget);
      // Khoản đã tất toán bằng đúng lần trả này, hạn 05/08 đã qua: xoá là quay
      // về `chưa trả` VÀ quay lại quá hạn (EC-07). Cả hai câu phải có.
      expect(
        find.textContaining('quay từ đã tất toán về còn nợ'),
        findsOneWidget,
      );
      expect(
        find.textContaining('xuất hiện lại trong danh sách quá hạn'),
        findsOneWidget,
      );
    });

    testWidgets('huỷ thì KHÔNG xoá gì', (tester) async {
      await pumpSheet(tester);
      await openConfirm(tester);

      // Trong dialog, không phải nút "Huỷ" của form phía sau nó.
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Huỷ'),
        ),
      );
      await tester.pumpAndSettle();

      verifyNever(() => paymentRepo.delete(any()));
    });

    testWidgets('xác nhận thì gọi delete đúng lần trả đó', (tester) async {
      when(() => paymentRepo.delete(any())).thenAnswer((_) async {});

      await pumpSheet(tester);
      await openConfirm(tester);

      await tester.tap(find.text('Xoá lần trả'));
      await tester.pumpAndSettle();

      verify(() => paymentRepo.delete(1)).called(1);
      expect(find.textContaining('Đã xoá lần trả'), findsOneWidget);
      // AppToast hẹn giờ tự dọn — để nó chạy hết, không thì test đổ vì timer.
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('xoá thất bại: toast lỗi, sheet vẫn mở — REQ-14', (
      tester,
    ) async {
      when(
        () => paymentRepo.delete(any()),
      ).thenThrow(Exception('database is locked'));

      await pumpSheet(tester);
      await openConfirm(tester);

      await tester.tap(find.text('Xoá lần trả'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.textContaining('Không xoá được lần trả'), findsOneWidget);
      expect(find.text('Lưu lần trả'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
