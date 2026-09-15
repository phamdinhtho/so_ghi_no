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

      // Changed on purpose by `BF-OVW-05` (2026-09-15): a fully settled contact
      // now sits inside the folded "Đã sạch nợ" group, so their row — and its
      // label — only shows once the group is opened. The label rule this test
      // guards is unchanged.
      expect(find.text('Đã sạch nợ · 1 người'), findsOneWidget);
      expect(find.text('sạch nợ'), findsNothing);

      await tester.tap(find.text('Đã sạch nợ · 1 người'));
      await tester.pumpAndSettle();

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

  // -------------------------------------------------------------------------
  // BF-OVW-05 — nhóm "Đã sạch nợ" trên màn
  // -------------------------------------------------------------------------
  group('BF-OVW-05 — nhóm "Đã sạch nợ"', () {
    const anhBa = Contact(id: 2, name: 'Anh Ba', colorIndex: 1, createdAt: 0);
    const chuNam = Contact(id: 3, name: 'Chú Năm', colorIndex: 2, createdAt: 0);

    Payment paid(int id, int debtId, int amount) => Payment(
      id: id,
      debtId: debtId,
      amount: amount,
      date: '2026-08-10',
      createdAt: 0,
    );

    testWidgets(
      'AC-OVW-05-08 — sổ ai cũng trả xong: "Không còn ai nợ", KHÔNG phải '
      '"Không có đối tác nào khớp" (regression)',
      (tester) async {
        when(() => contactRepo.getAll()).thenAnswer((_) async => [chiHoa]);
        await pump(
          tester,
          debts: [debt(id: 1)],
          payments: [paid(1, 1, 1000000)],
        );

        expect(find.text('Không còn ai nợ'), findsOneWidget);
        expect(find.text('Đã sạch nợ · 1 người'), findsOneWidget);
        // The lie this would have told once `rows` became empty: the book is
        // not being narrowed by anything.
        expect(find.text('Không có đối tác nào khớp'), findsNothing);
        expect(find.text('Chưa có ai trong sổ'), findsNothing);
      },
    );

    testWidgets(
      'AC-OVW-05-01 — người còn nợ ở trên, nhóm đếm đúng số người, chạm mở ra '
      'thấy từng người (REQ-3.1, REQ-4)',
      (tester) async {
        when(
          () => contactRepo.getAll(),
        ).thenAnswer((_) async => [chiHoa, anhBa, chuNam]);
        await pump(
          tester,
          debts: [
            debt(id: 1, contactId: 1), // Chi Hoa — còn nợ
            debt(id: 2, contactId: 2), // Anh Ba — trả xong
            debt(id: 3, contactId: 3), // Chú Năm — trả xong
          ],
          payments: [paid(1, 2, 1000000), paid(2, 3, 1000000)],
        );

        expect(find.text('Chi Hoa'), findsOneWidget);
        expect(find.text('Đã sạch nợ · 2 người'), findsOneWidget);
        expect(find.text('Anh Ba'), findsNothing);
        expect(find.text('Chú Năm'), findsNothing);
        expect(find.text('Không còn ai nợ'), findsNothing);

        await tester.tap(find.text('Đã sạch nợ · 2 người'));
        await tester.pumpAndSettle();
        expect(find.text('Anh Ba'), findsOneWidget);
        expect(find.text('Chú Năm'), findsOneWidget);

        // AF-03 — tap again folds it back, and the count stays.
        await tester.tap(find.text('Đã sạch nợ · 2 người'));
        await tester.pumpAndSettle();
        expect(find.text('Anh Ba'), findsNothing);
        expect(find.text('Đã sạch nợ · 2 người'), findsOneWidget);
      },
    );

    testWidgets('REQ-3.2 — không ai sạch nợ thì không có dòng nhóm', (
      tester,
    ) async {
      await pump(tester, debts: [debt(id: 1)]);
      expect(find.textContaining('Đã sạch nợ'), findsNothing);
    });

    testWidgets(
      'AC-OVW-05-07 — tất toán khoản cuối thì người đó vào nhóm NGAY (REQ-8)',
      (tester) async {
        when(
          () => contactRepo.getAll(),
        ).thenAnswer((_) async => [chiHoa, anhBa]);
        await pump(
          tester,
          debts: [debt(id: 1, contactId: 1), debt(id: 2, contactId: 2)],
          payments: [paid(1, 2, 1000000)],
        );
        expect(find.text('Đã sạch nợ · 1 người'), findsOneWidget);

        when(
          () => paymentRepo.create(
            debtId: any(named: 'debtId'),
            amount: any(named: 'amount'),
            date: any(named: 'date'),
            note: any(named: 'note'),
          ),
        ).thenAnswer((_) async => paid(9, 1, 1000000));
        when(
          () => paymentRepo.getAll(),
        ).thenAnswer((_) async => [paid(1, 2, 1000000), paid(9, 1, 1000000)]);

        final container = ProviderScope.containerOf(
          tester.element(find.byType(ContactsScreen)),
        );
        await container
            .read(paymentsProvider.notifier)
            .add(debtId: 1, amount: 1000000, date: '2026-08-24');
        await tester.pumpAndSettle();

        expect(find.text('Đã sạch nợ · 2 người'), findsOneWidget);
        expect(find.text('Không còn ai nợ'), findsOneWidget);
      },
    );
  });
}
