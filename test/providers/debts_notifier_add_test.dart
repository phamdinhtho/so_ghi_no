import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockDebtRepository extends Mock implements DebtRepository {}

/// What `DebtsNotifier.add` actually hands the repository — REQ-2, REQ-3,
/// REQ-8.
///
/// The repository is mocked, not the database: the notifier has no business
/// knowing whether sqflite is behind it, and what is worth pinning here is the
/// **arguments**. A direction quietly defaulted or a `dueDate` turned into a
/// string on the way through would still let every widget test pass while
/// writing the wrong row.
void main() {
  late MockDebtRepository repo;
  late ProviderContainer container;

  Debt created({
    DebtDirection direction = DebtDirection.lend,
    int principal = 1000000,
    String? dueDate,
  }) => Debt(
    id: 1,
    contactId: 7,
    direction: direction,
    principal: principal,
    date: '2026-08-22',
    dueDate: dueDate,
    createdAt: 0,
  );

  setUpAll(() {
    // mocktail needs a concrete instance before `any()` can stand in for a
    // non-nullable enum. Which member it is never matters — it is only a
    // placeholder while the matcher is registered.
    registerFallbackValue(DebtDirection.lend);
  });

  setUp(() {
    repo = MockDebtRepository();
    when(() => repo.getAll()).thenAnswer((_) async => const <Debt>[]);
    container = ProviderContainer(
      overrides: [debtRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  void stubCreate(Debt result) {
    when(
      () => repo.create(
        contactId: any(named: 'contactId'),
        direction: any(named: 'direction'),
        principal: any(named: 'principal'),
        date: any(named: 'date'),
        dueDate: any(named: 'dueDate'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async => result);
  }

  Future<Debt> add({
    required DebtDirection direction,
    int principal = 1000000,
    String? dueDate,
    String? note,
  }) {
    return container
        .read(debtsProvider.notifier)
        .add(
          contactId: 7,
          direction: direction,
          principal: principal,
          date: '2026-08-22',
          dueDate: dueDate,
          note: note,
        );
  }

  test(
    'lend đi qua nguyên vẹn, principal là int dương (REQ-2, BR-01)',
    () async {
      stubCreate(created());
      await container.read(debtsProvider.future);

      await add(direction: DebtDirection.lend);

      final call = verify(
        () => repo.create(
          contactId: 7,
          direction: captureAny(named: 'direction'),
          principal: captureAny(named: 'principal'),
          date: '2026-08-22',
          dueDate: any(named: 'dueDate'),
          note: any(named: 'note'),
        ),
      )..called(1);

      expect(call.captured[0], DebtDirection.lend);
      // `int`, không `double`/`num`, và dương. Kiểu được kiểm tra vì đây là chỗ
      // duy nhất số tiền rời khỏi tầng UI.
      expect(call.captured[1], isA<int>());
      expect(call.captured[1], 1000000);
    },
  );

  test(
    'borrow đi qua nguyên vẹn, KHÔNG bị đổi thành lend (REQ-3, BR-03)',
    () async {
      stubCreate(created(direction: DebtDirection.borrow));
      await container.read(debtsProvider.future);

      await add(direction: DebtDirection.borrow);

      final call = verify(
        () => repo.create(
          contactId: any(named: 'contactId'),
          direction: captureAny(named: 'direction'),
          principal: any(named: 'principal'),
          date: any(named: 'date'),
          dueDate: any(named: 'dueDate'),
          note: any(named: 'note'),
        ),
      )..called(1);

      expect(call.captured.single, DebtDirection.borrow);
    },
  );

  test(
    'dueDate: null đi qua nguyên vẹn, không bị gán hạn mặc định (REQ-8, BR-11)',
    () async {
      stubCreate(created());
      await container.read(debtsProvider.future);

      await add(direction: DebtDirection.lend);

      // `null`, không phải chuỗi rỗng và không phải hôm nay: một hạn tự sinh là
      // cách phát minh ra những khoản quá hạn chưa từng tồn tại.
      verify(
        () => repo.create(
          contactId: any(named: 'contactId'),
          direction: any(named: 'direction'),
          principal: any(named: 'principal'),
          date: any(named: 'date'),
          dueDate: null,
          note: any(named: 'note'),
        ),
      ).called(1);
    },
  );

  test('dueDate có giá trị thì giữ đúng chuỗi yyyy-MM-dd', () async {
    stubCreate(created(dueDate: '2026-09-30'));
    await container.read(debtsProvider.future);

    await add(direction: DebtDirection.lend, dueDate: '2026-09-30');

    verify(
      () => repo.create(
        contactId: any(named: 'contactId'),
        direction: any(named: 'direction'),
        principal: any(named: 'principal'),
        date: any(named: 'date'),
        dueDate: '2026-09-30',
        note: any(named: 'note'),
      ),
    ).called(1);
  });

  test('add gọi create ĐÚNG MỘT LẦN và nạp lại state (BR-21)', () async {
    stubCreate(created());
    await container.read(debtsProvider.future);

    await add(direction: DebtDirection.lend);

    verify(
      () => repo.create(
        contactId: any(named: 'contactId'),
        direction: any(named: 'direction'),
        principal: any(named: 'principal'),
        date: any(named: 'date'),
        dueDate: any(named: 'dueDate'),
        note: any(named: 'note'),
      ),
    ).called(1);
    // Twice: once for `build()`, once for the reload `add` does afterwards —
    // that reload is how `ledgerSummaryProvider` sees the new debt without any
    // invalidation.
    verify(() => repo.getAll()).called(2);
    expect(container.read(debtsProvider).hasValue, isTrue);
  });

  test(
    'lỗi từ repository propagate ra ngoài, KHÔNG thành AsyncValue.error',
    () async {
      // Rule 9: method imperative không tự bắt lỗi — UI phải try/catch. Nếu điều
      // này đổi, form sẽ đóng lại như thể đã lưu xong.
      when(
        () => repo.create(
          contactId: any(named: 'contactId'),
          direction: any(named: 'direction'),
          principal: any(named: 'principal'),
          date: any(named: 'date'),
          dueDate: any(named: 'dueDate'),
          note: any(named: 'note'),
        ),
      ).thenThrow(Exception('disk full'));
      await container.read(debtsProvider.future);

      await expectLater(
        add(direction: DebtDirection.lend),
        throwsA(isA<Exception>()),
      );
    },
  );
}
