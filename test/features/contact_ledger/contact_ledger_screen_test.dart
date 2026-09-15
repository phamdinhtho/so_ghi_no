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
import 'package:so_ghi_no/features/contact_ledger/contact_ledger_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

/// Kỳ vọng tiền dựng qua `money()`/`plusMoney()`/`minusMoney()` thay vì viết ký
/// tự thật: `formatMoney` in U+00A0 và U+2212, trông y hệt khoảng trắng và
/// hyphen, nên một literal viết tay ở đây tạo ra test fail mà diff trông như so
/// hai chuỗi giống nhau. Đã xảy ra hai lần trong repo này.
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
    required int id,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String date = '2026-08-01',
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: date,
    dueDate: dueDate,
    createdAt: 0,
  );

  Payment payment({int id = 1, int debtId = 1, required int amount}) => Payment(
    id: id,
    debtId: debtId,
    amount: amount,
    date: '2026-08-10',
    createdAt: 0,
  );

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Contact> contacts = const [anhNam],
    List<Debt> debts = const [],
    List<Payment> payments = const [],
    bool dark = false,
  }) async {
    when(() => contactRepo.getAll()).thenAnswer((_) async => contacts);
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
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
        // Theme thật, không `MaterialApp()` trần: `MoneyText` đọc một
        // `ThemeExtension`, thiếu nó là throw.
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const ContactLedgerScreen(contactId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('quy tắc hai con số — AC-OVW-02-02/-03, BR-21', () {
    testWidgets('nợ hai chiều hiện CẢ HAI tổng thành phần', (tester) async {
      await pump(
        tester,
        debts: [
          debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
          debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
        ],
      );

      expect(find.text('Bạn đang được nợ'), findsOneWidget);
      expect(find.text(plusMoney('600.000')), findsOneWidget);

      // Hai card thành phần, và mỗi con số xuất hiện đúng hai lần: một ở card,
      // một ở dòng khoản nợ của nó.
      expect(find.text('Phải thu'), findsOneWidget);
      expect(find.text('Phải trả'), findsOneWidget);
      expect(find.text(plusMoney('1.000.000')), findsNWidgets(2));
      expect(find.text(minusMoney('400.000')), findsNWidgets(2));
    });

    testWidgets('net == 0 đọc là BÙ TRỪ, không phải sạch nợ', (tester) async {
      // Số 0 đơn độc che mất hai khoản 5 triệu còn sống. Đây chính là bug đã
      // ship một lần ở dòng danh sách đối tác.
      await pump(
        tester,
        debts: [
          debt(id: 1, direction: DebtDirection.lend, principal: 5000000),
          debt(id: 2, direction: DebtDirection.borrow, principal: 5000000),
        ],
      );

      expect(find.text('Hai chiều đang bù trừ vừa khít'), findsOneWidget);
      expect(find.text(money('0')), findsOneWidget);
      expect(find.text('sạch nợ'), findsNothing);
      // `đã tất toán`, không phải `tất toán` trần: từ khi `BF-PAY-02` ship,
      // AppBar luôn có nút "Chọn để tất toán" trên một sổ còn khoản nợ — đó là
      // lối vào tính năng, không phải một tuyên bố về trạng thái. Thứ test này
      // canh vẫn nguyên: không có gì được nói hai khoản 5 triệu đã xong.
      expect(find.textContaining('đã tất toán'), findsNothing);

      // Quy mô thật vẫn nhìn thấy được, không bị con số 0 ăn mất.
      expect(find.text(plusMoney('5.000.000')), findsNWidgets(2));
      expect(find.text(minusMoney('5.000.000')), findsNWidgets(2));
    });

    testWidgets('chỉ một chiều thì KHÔNG hiện hai card', (tester) async {
      await pump(tester, debts: [debt(id: 1)]);

      expect(find.text('Phải thu'), findsNothing);
      expect(find.text('Phải trả'), findsNothing);
    });
  });

  group('ba trạng thái rỗng, ba câu chữ — AC-OVW-02-04/-05', () {
    test('bốn chuỗi tiêu đề khác nhau từng đôi một', () {
      // Dùng lại câu chữ giữa các trường hợp này là defect, không phải văn
      // phong: câu "chưa có gì" đặt vào chỗ "đã tất toán xong" đọc thành mất dữ
      // liệu. Bốn chuỗi thật được ghim bằng các test bên dưới.
      final titles = {
        'Chưa có ai trong sổ', // toàn cục — contacts_screen.dart
        'Chưa có khoản nợ nào với Anh Nam', // loại 1
        'Đã tất toán toàn bộ — không ai còn nợ ai', // loại 2
        'Chưa có lần trả nào', // loại 3 — debt_detail_screen.dart
      };
      expect(titles.length, 4);
    });

    testWidgets('chưa có khoản nợ nào: câu chữ NÊU TÊN đối tác', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Chưa có khoản nợ nào với Anh Nam'), findsOneWidget);
      expect(
        find.text('Ghi khoản nợ đầu tiên cho Anh Nam để bắt đầu theo dõi.'),
        findsOneWidget,
      );
      expect(find.text('Chưa có ai trong sổ'), findsNothing);
    });

    testWidgets('mọi khoản đã tất toán: câu chữ RIÊNG, danh sách vẫn còn', (
      tester,
    ) async {
      await pump(
        tester,
        debts: [debt(id: 1, principal: 1000000)],
        payments: [payment(id: 1, debtId: 1, amount: 1000000)],
      );

      expect(
        find.text('Đã tất toán toàn bộ — không ai còn nợ ai'),
        findsOneWidget,
      );
      expect(find.text('1 khoản đã tất toán vẫn còn trong sổ'), findsOneWidget);
      // Không phải hai câu chữ kia.
      expect(find.text('Chưa có khoản nợ nào với Anh Nam'), findsNothing);
      expect(find.text('Hai chiều đang bù trừ vừa khít'), findsNothing);

      // AF-02: khoản đã tất toán là bằng chứng "tôi đã trả rồi", nên nó vẫn
      // phải nằm trong danh sách, không bị ẩn sau bộ lọc nào.
      //
      // Changed on purpose by `BF-OVW-05` (2026-09-15): still in the list, but
      // folded under the counted row — one tap away, never removed.
      expect(find.text('Đã tất toán · 1 khoản'), findsOneWidget);
      expect(find.text('đã tất toán'), findsNothing);
      expect(find.text('Còn nợ · 1 khoản'), findsNothing);

      await tester.tap(find.text('Đã tất toán · 1 khoản'));
      await tester.pumpAndSettle();
      expect(find.text('đã tất toán'), findsOneWidget);
    });
  });

  testWidgets('quá hạn THẮNG trả một phần trên dòng khoản nợ — BR-19', (
    tester,
  ) async {
    await pump(
      tester,
      debts: [debt(id: 1, principal: 1000000, dueDate: '2026-08-01')],
      payments: [payment(id: 1, debtId: 1, amount: 400000)],
    );

    expect(find.text('quá hạn 21 ngày'), findsOneWidget);
    expect(find.text('trả một phần'), findsNothing);
    expect(find.text('hạn 01/08'), findsOneWidget);
    expect(find.text(plusMoney('600.000')), findsNWidgets(2));
  });

  testWidgets('khoản không có hạn thì không render gì cho hạn — BR-11', (
    tester,
  ) async {
    await pump(tester, debts: [debt(id: 1)]);

    expect(find.text('01/08/2026'), findsOneWidget);
    expect(find.textContaining('hạn'), findsNothing);
  });

  testWidgets('tên dài bị cắt một dòng, không đẩy số dư đi — EC-07', (
    tester,
  ) async {
    const longName =
        'Nguyễn Thị Hoàng Mai Anh Tuyết Ngọc Bích Trâm Phương Thảo Linh';
    await pump(
      tester,
      contacts: const [
        Contact(id: 1, name: longName, colorIndex: 0, createdAt: 0),
      ],
      debts: [debt(id: 1)],
    );

    final title = tester.widget<Text>(
      find.descendant(of: find.byType(AppBar), matching: find.text(longName)),
    );
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
    // Số dư vẫn ở đó, không bị tên đẩy ra khỏi màn hình: một ở header, một ở
    // dòng khoản nợ duy nhất.
    expect(find.text(plusMoney('1.000.000')), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('chạm một dòng mở chi tiết khoản nợ', (tester) async {
    await pump(tester, debts: [debt(id: 1)]);

    await tester.tap(find.text('01/08/2026'));
    await tester.pumpAndSettle();

    expect(find.text('Chi tiết khoản nợ'), findsOneWidget);
  });

  testWidgets('đối tác không còn thì RỜI màn hình, không hiện số dư — EC-08', (
    tester,
  ) async {
    when(() => contactRepo.getAll()).thenAnswer((_) async => const []);
    when(() => debtRepo.getAll()).thenAnswer((_) async => const []);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => const []);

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
          // Có một route dưới nó để `canPop()` đúng — đúng như khi người dùng
          // đi vào từ danh sách đối tác.
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ContactLedgerScreen(contactId: 1),
                    ),
                  ),
                  child: const Text('Mở sổ'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mở sổ'));
    await tester.pumpAndSettle();

    // Frame duy nhất trước khi pop hiện câu chữ trung tính, rồi màn hình tự
    // rời — không bao giờ hiện một số dư cho người không còn tồn tại.
    expect(find.text('Mở sổ'), findsOneWidget);
    expect(find.byType(ContactLedgerScreen), findsNothing);
  });

  testWidgets('dark mode: vẫn dựng đủ số dư và hai tổng thành phần', (
    tester,
  ) async {
    await pump(
      tester,
      dark: true,
      debts: [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 400000),
      ],
    );

    expect(find.text(plusMoney('600.000')), findsOneWidget);
    expect(find.text('Phải thu'), findsOneWidget);
    expect(find.text('Phải trả'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // -------------------------------------------------------------------------
  // BF-OVW-05 — trả dư luôn hiện, đã tất toán thu gọn
  // -------------------------------------------------------------------------
  group('BF-OVW-05 — "Trả dư" luôn hiện, "Đã tất toán" thu gọn', () {
    testWidgets(
      'AC-OVW-05-04 — người CHỈ có khoản trả dư KHÔNG bị báo "chưa có khoản nợ '
      'nào", và khoản đó hiện ngay, không cần mở gì (REQ-9.1)',
      (tester) async {
        await pump(
          tester,
          debts: [debt(id: 1, principal: 500000)],
          payments: [payment(id: 1, debtId: 1, amount: 550000)],
        );

        expect(find.text('Chưa có khoản nợ nào với Anh Nam'), findsNothing);
        expect(find.text('Trả dư · 1 khoản'), findsOneWidget);
        expect(find.textContaining('Đã tất toán ·'), findsNothing);
        // The row itself is on screen without any tap.
        expect(find.text('đã tất toán'), findsOneWidget);
      },
    );

    testWidgets(
      'thẻ số dư đếm CẢ khoản trả dư trong "N khoản đã tất toán", nhóm thu gọn '
      'thì KHÔNG',
      (tester) async {
        await pump(
          tester,
          debts: [
            debt(id: 1, principal: 500000, date: '2026-08-10'), // trả đúng
            debt(id: 2, principal: 500000, date: '2026-08-01'), // trả dư
          ],
          payments: [
            payment(id: 1, debtId: 1, amount: 500000),
            payment(id: 2, debtId: 2, amount: 600000),
          ],
        );

        // Both are settled; splitting the overpaid one into its own section
        // must not lower the figure the balance card prints.
        expect(
          find.text('2 khoản đã tất toán vẫn còn trong sổ'),
          findsOneWidget,
        );
        expect(find.text('Trả dư · 1 khoản'), findsOneWidget);
        expect(find.text('Đã tất toán · 1 khoản'), findsOneWidget);
      },
    );

    testWidgets('AC-OVW-05-06 — còn nợ ở trên, đã tất toán gom dưới dòng đếm', (
      tester,
    ) async {
      await pump(
        tester,
        debts: [
          debt(id: 1, date: '2026-08-20'),
          debt(id: 2, date: '2026-08-10'),
          debt(id: 3, date: '2026-08-05'),
        ],
        payments: [
          payment(id: 1, debtId: 2, amount: 1000000),
          payment(id: 2, debtId: 3, amount: 1000000),
        ],
      );

      expect(find.text('Còn nợ · 1 khoản'), findsOneWidget);
      expect(find.text('Đã tất toán · 2 khoản'), findsOneWidget);
      expect(find.text('đã tất toán'), findsNothing);

      await tester.tap(find.text('Đã tất toán · 2 khoản'));
      await tester.pumpAndSettle();
      expect(find.text('đã tất toán'), findsNWidgets(2));
    });

    testWidgets(
      'REQ-5 — mở nhóm ở sổ người A rồi màn nhận người B thì B đang thu gọn',
      (tester) async {
        const chiTu = Contact(
          id: 2,
          name: 'Chị Tư',
          colorIndex: 1,
          createdAt: 0,
        );
        final debts = [
          debt(id: 1), // Anh Nam
          const Debt(
            id: 2,
            contactId: 2,
            direction: DebtDirection.lend,
            principal: 1000000,
            date: '2026-08-01',
            createdAt: 0,
          ),
        ];
        final payments = [
          payment(id: 1, debtId: 1, amount: 1000000),
          payment(id: 2, debtId: 2, amount: 1000000),
        ];
        when(
          () => contactRepo.getAll(),
        ).thenAnswer((_) async => [anhNam, chiTu]);
        when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
        when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);

        Widget app(int contactId) => ProviderScope(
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
            home: ContactLedgerScreen(contactId: contactId),
          ),
        );

        await tester.pumpWidget(app(1));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Đã tất toán · 1 khoản'));
        await tester.pumpAndSettle();
        expect(find.text('đã tất toán'), findsOneWidget);

        // Same tree, same State, different contact — `didUpdateWidget`.
        await tester.pumpWidget(app(2));
        await tester.pumpAndSettle();
        expect(find.text('Chị Tư'), findsWidgets);
        expect(find.text('Đã tất toán · 1 khoản'), findsOneWidget);
        expect(find.text('đã tất toán'), findsNothing);
      },
    );

    testWidgets('dark mode: đoạn "Trả dư" và dòng nhóm dựng được', (
      tester,
    ) async {
      await pump(
        tester,
        dark: true,
        debts: [
          debt(id: 1, principal: 500000, date: '2026-08-10'),
          debt(id: 2, principal: 500000, date: '2026-08-01'),
        ],
        payments: [
          payment(id: 1, debtId: 1, amount: 500000),
          payment(id: 2, debtId: 2, amount: 600000),
        ],
      );

      expect(find.text('Trả dư · 1 khoản'), findsOneWidget);
      expect(find.text('Đã tất toán · 1 khoản'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
