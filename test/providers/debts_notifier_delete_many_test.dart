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

/// `DebtsNotifier.deleteMany` — `BF-DEBT-05` REQ-9, REQ-9.1, REQ-9.2.
///
/// The repository is mocked: what is worth pinning at this layer is the
/// **wiring** — the right ids reach the repository, the payment cache is really
/// dropped (a missed invalidate keeps deleted payments counting toward every
/// figure until restart, with no error anywhere), and a failure reaches the
/// caller instead of vanishing into an `AsyncValue`.
void main() {
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;
  late ProviderContainer container;

  Debt debt(int id) => Debt(
    id: id,
    contactId: 1,
    direction: DebtDirection.lend,
    principal: 100000,
    date: '2026-09-01',
    createdAt: 0,
  );

  setUp(() {
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    container = ProviderContainer(
      overrides: [
        debtRepositoryProvider.overrideWithValue(debtRepo),
        paymentRepositoryProvider.overrideWithValue(paymentRepo),
      ],
    );
    addTearDown(container.dispose);
  });

  test('gọi repository ĐÚNG các id và nạp lại state từ DB (REQ-9)', () async {
    var rows = [debt(1), debt(2), debt(3)];
    when(() => debtRepo.getAll()).thenAnswer((_) async => rows);
    when(() => debtRepo.deleteMany(any())).thenAnswer((_) async {
      rows = [debt(3)];
    });
    when(() => paymentRepo.getAll()).thenAnswer((_) async => const <Payment>[]);
    await container.read(debtsProvider.future);

    await container.read(debtsProvider.notifier).deleteMany({1, 2});

    final captured =
        verify(() => debtRepo.deleteMany(captureAny())).captured.single
            as Iterable<int>;
    expect(captured, unorderedEquals([1, 2]));
    expect(container.read(debtsProvider).requireValue, [debt(3)]);
  });

  test(
    'paymentsProvider bị ĐỌC LẠI sau khi xoá — lần trả của khoản đã xoá không '
    'còn bị đếm (REQ-9.2)',
    () async {
      when(() => debtRepo.getAll()).thenAnswer((_) async => [debt(1)]);
      when(() => debtRepo.deleteMany(any())).thenAnswer((_) async {});
      var payments = [
        const Payment(
          id: 10,
          debtId: 1,
          amount: 100000,
          date: '2026-09-02',
          createdAt: 0,
        ),
      ];
      when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);

      // Keep the payment provider alive the way a watching screen would, so an
      // invalidate has something to rebuild.
      final sub = container.listen(paymentsProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(debtsProvider.future);
      await container.read(paymentsProvider.future);
      expect(container.read(paymentsProvider).requireValue, hasLength(1));

      payments = const [];
      await container.read(debtsProvider.notifier).deleteMany({1});

      expect(await container.read(paymentsProvider.future), isEmpty);
      verify(() => paymentRepo.getAll()).called(2);
    },
  );

  test(
    'lỗi từ repository propagate ra caller, state KHÔNG đổi (Rule 9, REQ-9.1)',
    () async {
      when(() => debtRepo.getAll()).thenAnswer((_) async => [debt(1), debt(2)]);
      when(
        () => debtRepo.deleteMany(any()),
      ).thenThrow(Exception('database is locked'));
      await container.read(debtsProvider.future);

      await expectLater(
        container.read(debtsProvider.notifier).deleteMany({1}),
        throwsA(isA<Exception>()),
      );

      // Không thành AsyncValue.error — màn hình phải tự bắt và báo, và danh sách
      // đang hiện vẫn là danh sách đúng vì transaction đã rollback.
      final state = container.read(debtsProvider);
      expect(state.hasError, isFalse);
      expect(state.requireValue, [debt(1), debt(2)]);
      // Chỉ lần nạp của build(), không có lần nạp lại nào sau lỗi.
      verify(() => debtRepo.getAll()).called(1);
    },
  );
}
