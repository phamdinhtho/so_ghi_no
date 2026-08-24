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
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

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

  Debt debt({
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String? dueDate,
    String? note,
  }) => Debt(
    id: 1,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    dueDate: dueDate,
    note: note,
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

  Future<void> pump(
    WidgetTester tester, {
    required Debt theDebt,
    List<Payment> payments = const [],
    bool dark = false,
  }) async {
    when(() => contactRepo.getAll()).thenAnswer((_) async => const [anhNam]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => [theDebt]);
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
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const DebtDetailScreen(debtId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('TRẢ DƯ: còn lại là SỐ ÂM, và số dư đối tác không tính khoản đó', (
    tester,
  ) async {
    // AC-OVW-02-07 đòi cả hai điều cùng đúng trên cùng một bộ dữ liệu, nên test
    // này khẳng định cả hai: màn hình hiện −200.000 đ, còn tổng của đối tác
    // không bị số âm đó kéo xuống.
    final theDebt = debt(principal: 1000000);
    final payments = [payment(id: 1, amount: 1200000)];

    await pump(tester, theDebt: theDebt, payments: payments);

    expect(find.text(plusMoney('1.000.000')), findsOneWidget); // Gốc
    expect(find.text(money('1.200.000')), findsNWidgets(2)); // Đã trả + lần trả
    expect(find.text(minusMoney('200.000')), findsOneWidget); // Còn lại
    expect(find.text('Đã trả dư'), findsOneWidget);
    expect(
      find.text(
        'Số còn lại là số âm, và số dư của Anh Nam không tính khoản này.',
      ),
      findsOneWidget,
    );

    final totals = DebtCalc.contactTotals(1, [theDebt], payments);
    expect(totals.receivable, 0);
    expect(totals.payable, 0);
    expect(totals.net, 0);
  });

  testWidgets('mọi lần trả đều hiện, kèm ngày và số tiền — AC-OVW-02-09', (
    tester,
  ) async {
    await pump(
      tester,
      theDebt: debt(principal: 1000000),
      payments: [
        payment(id: 3, amount: 300000, date: '2026-08-15'),
        payment(id: 2, amount: 200000, date: '2026-08-10'),
        payment(
          id: 1,
          amount: 100000,
          date: '2026-08-05',
          note: 'trả tiền mặt',
        ),
      ],
    );

    // Scrolls the list to the end first. `BF-RMD-02` added a "Nhắc nợ" button
    // above this section, and a lazy `ListView` does not build rows that have
    // never been on screen — without this the oldest payment is absent from the
    // tree rather than absent from the app.
    await tester.scrollUntilVisible(
      find.text('Trả ngày 05/08/2026'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Các lần trả · 3 lần'), findsOneWidget);
    expect(find.text('Trả ngày 15/08/2026'), findsOneWidget);
    expect(find.text('Trả ngày 10/08/2026'), findsOneWidget);
    expect(find.text('Trả ngày 05/08/2026'), findsOneWidget);
    expect(find.text('trả tiền mặt'), findsOneWidget);

    // Số tiền của một lần trả là TRUNG TÍNH: không dấu, không chiều. Một lần
    // trả không có chiều riêng — nó làm GIẢM khoản phải thu, nên `+300.000 đ`
    // sẽ đọc như một khoản phải thu mới.
    expect(find.text(money('300.000')), findsOneWidget);
    expect(find.text(money('200.000')), findsOneWidget);
    expect(find.text(money('100.000')), findsOneWidget);
    expect(find.text(plusMoney('300.000')), findsNothing);

    // Đã trả 600.000 / còn lại 400.000.
    expect(find.text(money('600.000')), findsOneWidget);
    expect(find.text(plusMoney('400.000')), findsOneWidget);
    expect(find.text('trả một phần'), findsOneWidget);
  });

  testWidgets('quá hạn + trả một phần hiện badge QUÁ HẠN — BR-19', (
    tester,
  ) async {
    await pump(
      tester,
      theDebt: debt(principal: 1000000, dueDate: '2026-08-05'),
      payments: [payment(id: 1, amount: 400000)],
    );

    expect(find.text('quá hạn 17 ngày'), findsOneWidget);
    expect(find.text('trả một phần'), findsNothing);
    expect(find.text('01/08/2026'), findsOneWidget); // ngày phát sinh
    expect(find.text('05/08/2026'), findsOneWidget); // hạn trả
  });

  testWidgets('không có hạn thì NÓI RA, không để trống — BR-11', (
    tester,
  ) async {
    await pump(tester, theDebt: debt(note: 'tiền sửa xe'));

    expect(find.text('Không có hạn'), findsOneWidget);
    expect(find.text('tiền sửa xe'), findsOneWidget);
    expect(find.text('Anh Nam'), findsOneWidget);
    expect(find.text('chưa trả'), findsOneWidget);
  });

  testWidgets('chưa có lần trả nào: câu chữ RIÊNG, khác hai loại kia', (
    tester,
  ) async {
    await pump(tester, theDebt: debt());

    expect(find.text('Chưa có lần trả nào'), findsOneWidget);
    expect(find.text('Khoản này chưa được trả đồng nào.'), findsOneWidget);
    expect(find.textContaining('Chưa có khoản nợ nào'), findsNothing);
    expect(find.text('Chưa có ai trong sổ'), findsNothing);
  });

  testWidgets('khoản đã tất toán vẫn xem được — AF-02', (tester) async {
    await pump(
      tester,
      theDebt: debt(principal: 1000000, dueDate: '2026-08-01'),
      payments: [payment(id: 1, amount: 1000000, date: '2026-08-20')],
    );

    expect(find.text('đã tất toán'), findsOneWidget);
    // BR-16: đã tất toán thì thoát cảnh báo hạn, kể cả khi trả muộn.
    expect(find.textContaining('quá hạn'), findsNothing);
    expect(find.text(money('0')), findsOneWidget);
  });

  testWidgets('dark mode: khoản trả dư vẫn hiện số âm', (tester) async {
    await pump(
      tester,
      dark: true,
      theDebt: debt(direction: DebtDirection.borrow, principal: 1000000),
      payments: [payment(id: 1, amount: 1200000)],
    );

    // Chiều `borrow` trả dư: gốc là −1.000.000 đ, còn lại lật dấu thành
    // +200.000 đ — mình trả quá thì bây giờ họ nợ mình.
    expect(find.text(minusMoney('1.000.000')), findsOneWidget);
    expect(find.text(plusMoney('200.000')), findsOneWidget);
    expect(find.text('Đã trả dư'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
