import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/data/repositories/debt_repository.dart';
import 'package:so_ghi_no/data/repositories/payment_repository.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

class MockDebtRepository extends Mock implements DebtRepository {}

class MockPaymentRepository extends Mock implements PaymentRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// Ngày cố định — notifier thật đọc đồng hồ và hẹn timer nửa đêm.
class _FixedDate extends CurrentDateNotifier {
  @override
  DateTime build() => DateTime(2026, 8, 22);
}

/// `AC-SET-01-06` / REQ-6 — **không cài đặt nào ở màn hình này đổi một con số
/// nghiệp vụ.**
///
/// Hôm nay điều đó đúng, nhưng đúng do cấu trúc chứ không do có gì canh: ghi cài
/// đặt chỉ chạm bảng `settings`, và `SettingsNotifier` không `invalidate`
/// `debtsProvider`/`paymentsProvider`/`contactsProvider`. Một lần refactor thêm
/// đúng một dòng `invalidate` "cho chắc" là đủ để tính chất đó mất, và sẽ không
/// có test nào đỏ. File này là test đó.
///
/// Nó cũng là chỗ trả lời `BR-04` ở tầng số học: đổi đơn vị tiền là đổi **nhãn**,
/// nên từng `int` đồng phải bằng **chính nó** sau khi đổi — không tỷ giá, không
/// nhân, không chia.
void main() {
  late MockContactRepository contactRepo;
  late MockDebtRepository debtRepo;
  late MockPaymentRepository paymentRepo;
  late MockSettingsRepository settingsRepo;

  setUpAll(() {
    registerFallbackValue(const AppSettings());
    registerFallbackValue(DebtDirection.lend);
    registerFallbackValue(
      const Contact(id: 0, name: '', colorIndex: 0, createdAt: 0),
    );
    registerFallbackValue(
      const Debt(
        id: 0,
        contactId: 0,
        direction: DebtDirection.lend,
        principal: 0,
        date: '2026-01-01',
        createdAt: 0,
      ),
    );
    registerFallbackValue(
      const Payment(
        id: 0,
        debtId: 0,
        amount: 0,
        date: '2026-01-01',
        createdAt: 0,
      ),
    );
  });

  const chiHoa = Contact(id: 1, name: 'Chi Hoa', colorIndex: 0, createdAt: 0);

  /// Một sổ có đủ các trường hợp mà lát cắt này đi qua khi hiển thị: quá hạn,
  /// trả một phần, hai chiều, và **trả dư** (số còn lại âm, `BR-15`).
  final debts = [
    const Debt(
      id: 1,
      contactId: 1,
      direction: DebtDirection.lend,
      principal: 1000000,
      date: '2026-07-01',
      dueDate: '2026-08-01',
      createdAt: 0,
    ),
    const Debt(
      id: 2,
      contactId: 1,
      direction: DebtDirection.borrow,
      principal: 500000,
      date: '2026-08-05',
      createdAt: 0,
    ),
    const Debt(
      id: 3,
      contactId: 1,
      direction: DebtDirection.lend,
      principal: 200000,
      date: '2026-08-10',
      createdAt: 0,
    ),
  ];

  final payments = [
    const Payment(
      id: 1,
      debtId: 1,
      amount: 400000,
      date: '2026-08-10',
      createdAt: 0,
    ),
    // Trả dư: 300.000 cho một khoản 200.000.
    const Payment(
      id: 2,
      debtId: 3,
      amount: 300000,
      date: '2026-08-12',
      createdAt: 0,
    ),
  ];

  setUp(() {
    contactRepo = MockContactRepository();
    debtRepo = MockDebtRepository();
    paymentRepo = MockPaymentRepository();
    settingsRepo = MockSettingsRepository();

    when(() => contactRepo.getAll()).thenAnswer((_) async => [chiHoa]);
    when(() => debtRepo.getAll()).thenAnswer((_) async => debts);
    when(() => paymentRepo.getAll()).thenAnswer((_) async => payments);
    when(
      () => settingsRepo.load(),
    ).thenAnswer((_) async => const AppSettings());
    when(() => settingsRepo.save(any())).thenAnswer((_) async {});
  });

  Future<ProviderContainer> loadedContainer() async {
    final container = ProviderContainer(
      overrides: [
        contactRepositoryProvider.overrideWithValue(contactRepo),
        debtRepositoryProvider.overrideWithValue(debtRepo),
        paymentRepositoryProvider.overrideWithValue(paymentRepo),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        currentDateProvider.overrideWith(_FixedDate.new),
      ],
    );
    addTearDown(container.dispose);

    await container.read(contactsProvider.future);
    await container.read(debtsProvider.future);
    await container.read(paymentsProvider.future);
    await container.read(settingsProvider.future);
    return container;
  }

  test('đổi đơn vị tiền: từng int đồng trong các tổng bằng CHÍNH NÓ', () async {
    final container = await loadedContainer();

    final before = container.read(ledgerSummaryProvider).requireValue;
    // Không so hai số 0 với nhau: nếu sổ rỗng thì test này không chứng minh gì.
    expect(before.receivable, isNot(0));
    expect(before.payable, isNot(0));

    await container
        .read(settingsProvider.notifier)
        .save(const AppSettings(currencyCode: 'USD'));

    // Cài đặt thật sự đã đổi — nếu không, phần dưới đúng một cách vô nghĩa.
    expect(container.read(settingsProvider).requireValue.currencyCode, 'USD');
    expect(container.read(currencySymbolProvider), isNot('đ'));

    final after = container.read(ledgerSummaryProvider).requireValue;
    expect(after.receivable, before.receivable);
    expect(after.payable, before.payable);
    expect(after.net, before.net);
    expect(after.overdueCount, before.overdueCount);
    expect(after.debtCount, before.debtCount);
  });

  test('đổi giao diện cũng không đổi con số nào', () async {
    final container = await loadedContainer();
    final before = container.read(ledgerSummaryProvider).requireValue;

    await container
        .read(settingsProvider.notifier)
        .save(const AppSettings(themeMode: ThemeMode.dark));

    final after = container.read(ledgerSummaryProvider).requireValue;
    expect(after, before);
  });

  test(
    'ghi cài đặt không sinh một lệnh ghi nào vào debts/payments/contacts',
    () async {
      final container = await loadedContainer();

      await container
          .read(settingsProvider.notifier)
          .save(const AppSettings(currencyCode: 'JPY'));

      verify(() => settingsRepo.save(any())).called(1);

      // Cài đặt không được là đường vòng để sửa dữ liệu nghiệp vụ.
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
      verifyNever(() => debtRepo.update(any()));
      verifyNever(() => debtRepo.delete(any()));
      verifyNever(
        () => paymentRepo.create(
          debtId: any(named: 'debtId'),
          amount: any(named: 'amount'),
          date: any(named: 'date'),
          note: any(named: 'note'),
        ),
      );
      verifyNever(() => paymentRepo.update(any()));
      verifyNever(() => paymentRepo.delete(any()));
      verifyNever(
        () => contactRepo.create(
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          note: any(named: 'note'),
          colorIndex: any(named: 'colorIndex'),
        ),
      );
      verifyNever(() => contactRepo.update(any()));
      verifyNever(() => contactRepo.delete(any()));
    },
  );

  test('ghi cài đặt không truy vấn lại debts/payments/contacts', () async {
    // Đây là chỗ một dòng `ref.invalidate(debtsProvider)` thêm "cho chắc" sẽ
    // đỏ. Nó không chỉ là một truy vấn vô ích: nó làm code TRÔNG NHƯ một cài đặt
    // có thể ảnh hưởng tới dữ liệu nghiệp vụ, và `AC-SET-01-06` được bảo vệ đúng
    // bằng việc dòng đó không tồn tại.
    final container = await loadedContainer();
    container.read(ledgerSummaryProvider);

    await container
        .read(settingsProvider.notifier)
        .save(const AppSettings(currencyCode: 'EUR'));
    container.read(ledgerSummaryProvider);

    verify(() => debtRepo.getAll()).called(1);
    verify(() => paymentRepo.getAll()).called(1);
    verify(() => contactRepo.getAll()).called(1);
  });
}
