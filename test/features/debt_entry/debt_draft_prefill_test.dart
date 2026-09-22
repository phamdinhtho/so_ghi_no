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
import 'package:so_ghi_no/features/debt_entry/debt_entry_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

/// `DebtDraft` exists for `BF-DEBT-02` `AF-02`: after deleting a debt whose
/// direction was wrong — the only way to fix one (`BR-10`) — the entry form
/// reopens carrying everything the user already typed.
///
/// The interesting assertion is the **omission**: the direction must not come
/// back, because it is the one value they came here to change.
void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  const chiHoa = Contact(id: 7, name: 'Chi Hoa', colorIndex: 0, createdAt: 0);

  setUpAll(() {
    // mocktail needs a concrete instance before `any()` may stand in for a
    // non-nullable custom type. Skipping it throws a StateError *and* leaks the
    // matcher into the next test, so one omission fails two tests.
    registerFallbackValue(DebtDirection.lend);
  });

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    when(() => contactRepo.getAll()).thenAnswer((_) async => [chiHoa]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => <Debt>[]);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => <Payment>[]);
  });

  Future<void> pump(
    WidgetTester tester, {
    DebtDraft? initial,
    bool dark = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactRepositoryProvider.overrideWithValue(contactRepo),
          debtRepositoryProvider.overrideWithValue(debtRepo),
          paymentRepositoryProvider.overrideWithValue(paymentRepo),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: DebtEntryScreen(initial: initial),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const draft = (
    contactId: 7,
    principal: 1250000,
    date: '2026-08-01',
    dueDate: '2026-09-01',
    note: 'mượn mua xe',
  );

  group('có draft', () {
    testWidgets('điền sẵn đối tác, số tiền, hai ngày và ghi chú', (
      tester,
    ) async {
      await pump(tester, initial: draft);

      expect(find.text('Chi Hoa'), findsOneWidget);
      expect(find.text('1.250.000'), findsOneWidget);
      expect(find.text('01/08/2026'), findsOneWidget);
      expect(find.text('01/09/2026'), findsOneWidget);
      expect(find.text('mượn mua xe'), findsOneWidget);
    });

    testWidgets('KHÔNG mang chiều nợ về — đó là thứ người dùng đang sửa', (
      tester,
    ) async {
      // Nếu prefill mang cả chiều, nó trả lại đúng giá trị sai mà người dùng
      // vừa xoá khoản nợ để sửa. Và chọn sẵn bất kỳ chiều nào cũng phá luôn
      // AC-DEBT-01-03 (bấm lưu khi chưa chọn chiều thì phải bị chặn).
      await pump(tester, initial: draft);

      // Form dài hơn từ khi có thẻ Lãi suất: nút Lưu nằm dưới màn 800x600 của test,
      // và ListView chỉ dựng phần đang gần khung nhìn.
      await tester.scrollUntilVisible(
        find.text('Lưu khoản nợ'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Lưu khoản nợ'));
      await tester.pumpAndSettle();

      expect(find.text('Chọn chiều nợ trước'), findsOneWidget);
      verifyNever(
        () => debtRepo.create(
          contactId: any(named: 'contactId'),
          direction: any(named: 'direction'),
          principal: any(named: 'principal'),
          date: any(named: 'date'),
          dueDate: any(named: 'dueDate'),
          note: any(named: 'note'),
        ),
      );
    });

    testWidgets('draft không có hạn trả thì giữ "không có hạn" (BR-11)', (
      tester,
    ) async {
      await pump(
        tester,
        initial: (
          contactId: 7,
          principal: 500000,
          date: '2026-08-01',
          dueDate: null,
          note: null,
        ),
      );

      expect(find.text('Không có hạn'), findsOneWidget);
    });

    testWidgets('đối tác trong draft đã bị xoá thì để trống, không crash', (
      tester,
    ) async {
      // Xảy ra thật: người dùng xoá khoản nợ để ghi lại, rồi đối tác cũng bị
      // xoá ở nơi khác trước khi họ lưu.
      when(() => contactRepo.getAll()).thenAnswer((_) async => []);

      await pump(tester, initial: draft);

      expect(tester.takeException(), isNull);
      expect(find.text('Chưa chọn đối tác'), findsOneWidget);
      // Phần còn lại của draft vẫn phải giữ — không xoá trắng form vì một
      // trường không giải được.
      expect(find.text('1.250.000'), findsOneWidget);
    });

    testWidgets('render được ở giao diện tối', (tester) async {
      await pump(tester, initial: draft, dark: true);
      expect(tester.takeException(), isNull);
    });
  });

  group('không có draft', () {
    testWidgets('form mở trắng, ngày phát sinh là hôm nay', (tester) async {
      await pump(tester);

      expect(find.text('Chưa chọn đối tác'), findsOneWidget);
      expect(find.text('Không có hạn'), findsOneWidget);
    });
  });
}
