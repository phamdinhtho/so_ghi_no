import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

/// Overrides `currentDateProvider` with a fixed date so tests control "today".
///
/// The real notifier reads the wall clock and schedules a midnight timer; a test
/// that used it would be date-dependent and would leave a pending timer behind.
class _FixedDate extends CurrentDateNotifier {
  _FixedDate(this._value);

  final DateTime _value;

  @override
  DateTime build() => _value;
}

void main() {
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;

  Debt debt({
    int id = 1,
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String? dueDate,
  }) => Debt(
    id: id,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: '2026-08-01',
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

  ProviderContainer containerWith({
    required List<Debt> debts,
    List<Payment> payments = const [],
    DateTime? today,
  }) {
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);
    final container = ProviderContainer(
      overrides: [
        debtRepositoryProvider.overrideWithValue(debtRepo),
        paymentRepositoryProvider.overrideWithValue(paymentRepo),
        currentDateProvider.overrideWith(
          () => _FixedDate(today ?? DateTime(2026, 8, 22)),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Waits for both AsyncNotifiers to resolve.
  Future<void> settle(ProviderContainer c) async {
    await c.read(debtsProvider.future);
    await c.read(paymentsProvider.future);
  }

  setUpAll(() {
    // mocktail needs a concrete instance before `any()` may stand in for a
    // non-nullable custom type.
    registerFallbackValue(DebtDirection.lend);
  });

  setUp(() {
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
  });

  test('AsyncLoading khi một trong hai nguồn chưa xong', () {
    // Báo một con số trước khi payments về nghĩa là hiện mọi khoản như chưa trả
    // đồng nào — sai mà trông rất hợp lý.
    final c = containerWith(debts: [debt()]);
    expect(c.read(ledgerSummaryProvider).isLoading, isTrue);
  });

  test('tách đúng hai chiều và tính net', () async {
    final c = containerWith(
      debts: [
        debt(id: 1, direction: DebtDirection.lend, principal: 3000000),
        debt(id: 2, direction: DebtDirection.borrow, principal: 1000000),
      ],
    );
    await settle(c);

    final s = c.read(ledgerSummaryProvider).requireValue;
    expect(s.receivable, 3000000);
    expect(s.payable, 1000000);
    expect(s.net, 2000000);
    expect(s.debtCount, 2);
  });

  test('khoản TRẢ DƯ không kéo tổng phải thu xuống (BR-22)', () async {
    final c = containerWith(
      debts: [
        debt(id: 1, direction: DebtDirection.lend, principal: 1000000),
        debt(id: 2, direction: DebtDirection.lend, principal: 500000),
      ],
      payments: [payment(id: 1, debtId: 1, amount: 1200000)],
    );
    await settle(c);

    // 500.000, không phải 300.000: số âm của khoản trả dư là chuyện của riêng
    // khoản đó, không phải khoản giảm nợ của người khác.
    expect(c.read(ledgerSummaryProvider).requireValue.receivable, 500000);
  });

  test('tổng đổi NGAY sau khi ghi thêm khoản nợ, không cần restart', () async {
    final c = containerWith(debts: [debt(id: 1, principal: 1000000)]);
    await settle(c);
    expect(c.read(ledgerSummaryProvider).requireValue.receivable, 1000000);

    final added = debt(id: 2, principal: 500000);
    when(
      () => debtRepo.getAll(),
    ).thenAnswer((_) async => [debt(id: 1, principal: 1000000), added]);
    when(
      () => debtRepo.create(
        contactId: any(named: 'contactId'),
        direction: any(named: 'direction'),
        principal: any(named: 'principal'),
        date: any(named: 'date'),
        dueDate: any(named: 'dueDate'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async => added);

    await c
        .read(debtsProvider.notifier)
        .add(
          contactId: 1,
          direction: DebtDirection.lend,
          principal: 500000,
          date: '2026-08-20',
        );

    expect(c.read(ledgerSummaryProvider).requireValue.receivable, 1500000);
  });

  test('đếm quá hạn: đến hạn hôm nay chưa tính, hôm qua thì có', () async {
    final c = containerWith(
      debts: [
        debt(id: 1, dueDate: '2026-08-22'), // hôm nay
        debt(id: 2, dueDate: '2026-08-21'), // hôm qua
        debt(id: 3, dueDate: null),
      ],
      today: DateTime(2026, 8, 22),
    );
    await settle(c);

    expect(c.read(ledgerSummaryProvider).requireValue.overdueCount, 1);
  });

  test(
    'QUA NGÀY làm overdueCount tăng mà KHÔNG có thao tác ghi nào (EC-08)',
    () async {
      // Đây là hồi quy cho bug thật: `ledgerSummaryProvider` từng gọi
      // `todayDateOnly()` ngay trong thân `Provider`. `Provider` chỉ chạy lại
      // khi thứ nó watch đổi, nên app mở qua nửa đêm mà không ghi gì thì con số
      // quá hạn giữ nguyên theo ngày cũ. Số học không sai — cái ngày nó nhận
      // vào đã cũ.
      final debts = [debt(id: 1, dueDate: '2026-08-22')];

      final before = containerWith(debts: debts, today: DateTime(2026, 8, 22));
      await settle(before);
      expect(
        before.read(ledgerSummaryProvider).requireValue.overdueCount,
        0,
        reason: 'ngày 22: đến hạn hôm nay, chưa quá hạn',
      );

      final after = containerWith(debts: debts, today: DateTime(2026, 8, 23));
      await settle(after);
      expect(
        after.read(ledgerSummaryProvider).requireValue.overdueCount,
        1,
        reason: 'ngày 23: cùng dữ liệu, không ghi gì, nhưng đã quá hạn',
      );
    },
  );

  test('debtCount đếm CẢ khoản đã tất toán', () async {
    // Nó dùng để phân biệt "chưa có khoản nợ nào" với "mọi khoản đã tất toán",
    // nên nó phải đếm cả khoản đã xong.
    final c = containerWith(
      debts: [debt(id: 1, principal: 1000000)],
      payments: [payment(id: 1, debtId: 1, amount: 1000000)],
    );
    await settle(c);

    final s = c.read(ledgerSummaryProvider).requireValue;
    expect(s.debtCount, 1);
    expect(s.receivable, 0);
    expect(s.net, 0);
  });
}
