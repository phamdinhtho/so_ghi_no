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
import 'package:so_ghi_no/features/contacts/contacts_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  const chiHoa = Contact(id: 1, name: 'Chi Hoa', colorIndex: 0, createdAt: 0);

  Debt debt({
    required int id,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    int contactId = 1,
  }) => Debt(
    id: id,
    contactId: contactId,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
    createdAt: 0,
  );

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    when(() => contactRepo.getAll()).thenAnswer((_) async => [chiHoa]);
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Debt> debts = const [],
    List<Payment> payments = const [],
  }) async {
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactRepositoryProvider.overrideWithValue(contactRepo),
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const ContactsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('dòng đối tác — bù trừ KHÔNG được đọc thành sạch nợ', () {
    testWidgets(
      'nợ hai chiều bù nhau bằng 0 hiện "bù trừ", KHÔNG hiện "sạch nợ"',
      (tester) async {
        // Hồi quy cho một bug chỉ thấy được khi đi qua giao diện thật: dòng này
        // từng kiểm `balance == 0` rồi in "sạch nợ", nên một người đang nợ 1tr
        // VÀ được nợ 1tr đọc thành hết nợ — trong khi màn Tổng quan cùng lúc
        // nói đúng là "bù trừ vừa khít". Hai màn hình mâu thuẫn về cùng một
        // người (`BR-21`).
        await pump(
          tester,
          debts: [
            debt(id: 1, direction: DebtDirection.lend),
            debt(id: 2, direction: DebtDirection.borrow),
          ],
        );

        expect(find.text('bù trừ'), findsOneWidget);
        expect(find.text('sạch nợ'), findsNothing);
        // Và quy mô thật không bị ẩn sau con số 0.
        expect(find.text(money('1.000.000')), findsOneWidget);
      },
    );

    testWidgets('chưa có khoản nợ nào thì "sạch nợ" là đúng', (tester) async {
      await pump(tester);

      expect(find.text('sạch nợ'), findsOneWidget);
      expect(find.text('bù trừ'), findsNothing);
    });

    testWidgets('mọi khoản đã tất toán thì "sạch nợ" là đúng', (tester) async {
      await pump(
        tester,
        debts: [debt(id: 1, principal: 1000000)],
        payments: [
          const Payment(
            id: 1,
            debtId: 1,
            amount: 1000000,
            date: '2026-08-10',
            createdAt: 0,
          ),
        ],
      );

      expect(find.text('sạch nợ'), findsOneWidget);
      expect(find.text('bù trừ'), findsNothing);
    });

    testWidgets('bù trừ LỆCH nhau thì hiện số dư có dấu, không phải "bù trừ"', (
      tester,
    ) async {
      await pump(
        tester,
        debts: [
          debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
          debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
        ],
      );

      expect(find.text(plusMoney('600.000')), findsOneWidget);
      expect(find.text('bù trừ'), findsNothing);
      expect(find.text('sạch nợ'), findsNothing);
    });

    testWidgets('chỉ phải trả thì hiện dấu trừ và nhãn phải trả', (
      tester,
    ) async {
      await pump(
        tester,
        debts: [
          debt(id: 1, direction: DebtDirection.borrow, principal: 400000),
        ],
      );

      expect(find.text(minusMoney('400.000')), findsOneWidget);
      expect(find.text('phải trả'), findsOneWidget);
    });
  });

  testWidgets('danh sách rỗng mời thêm người đầu tiên', (tester) async {
    when(() => contactRepo.getAll()).thenAnswer((_) async => []);
    await pump(tester);

    expect(find.text('Chưa có ai trong sổ'), findsOneWidget);
    expect(find.text('Thêm người đầu tiên'), findsOneWidget);
  });

  testWidgets('render được ở giao diện tối', (tester) async {
    when(() => debtRepo.getAll()).thenAnswer(
      (_) async => [
        debt(id: 1, direction: DebtDirection.lend),
        debt(id: 2, direction: DebtDirection.borrow),
      ],
    );
    when(() => paymentRepo.getAll()).thenAnswer((_) async => []);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactRepositoryProvider.overrideWithValue(contactRepo),
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
        ],
        child: MaterialApp(theme: AppTheme.dark, home: const ContactsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('bù trừ'), findsOneWidget);
  });
}
