import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/payee_account.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/features/settings/widgets/payee_account_sheet.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// `BF-SET-03`'s form, and mostly one assertion repeated: **the account number
/// that gets saved is the account number the user meant.**
///
/// The first version of this form cleaned separators by reassigning the
/// controller from inside its own `onChanged`. It looked right and passed
/// analysis; typing "1023 4567-890" on a real keyboard left the field holding
/// "1023", because assigning `controller.value` while the framework is still
/// delivering that edit re-enters the edit pipeline and the rest is dropped.
/// Nothing in the suite covered it because no test had typed a separator.
void main() {
  late MockSettingsRepository repo;
  AppSettings? saved;

  setUpAll(() {
    registerFallbackValue(const AppSettings());
  });

  setUp(() {
    saved = null;
    repo = MockSettingsRepository();
    when(() => repo.load()).thenAnswer((_) async => const AppSettings());
    when(() => repo.save(any())).thenAnswer((invocation) async {
      saved = invocation.positionalArguments.first as AppSettings;
    });
  });

  Future<void> pump(
    WidgetTester tester, {
    AppSettings settings = const AppSettings(),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: PayeeAccountSheet(settings: settings)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder accountField() => find.ancestor(
    of: find.text('Số tài khoản'),
    matching: find.byType(TextField),
  );

  Finder holderField() => find.ancestor(
    of: find.text('Chủ tài khoản'),
    matching: find.byType(TextField),
  );

  group('EC-01 — số tài khoản dán vào có dấu phân cách', () {
    testWidgets('spaces and dashes are dropped, every digit survives', (
      tester,
    ) async {
      await pump(tester);

      await tester.enterText(accountField(), '1023 4567-890');
      await tester.pump();

      // The bug this file exists for. Asserting the *full* number, because the
      // failure mode was not a wrong character — it was a truncated one, and a
      // truncated account number is a valid-looking account number belonging to
      // somebody else.
      expect(find.text('10234567890'), findsOneWidget);
    });

    testWidgets('handles the shapes banking apps actually copy out', (
      tester,
    ) async {
      for (final input in [
        '1234 5678 90',
        '1234-5678-90',
        '1234.5678.90',
        ' 123456789 0 ',
      ]) {
        await pump(tester);
        await tester.enterText(accountField(), input);
        await tester.pump();

        expect(
          find.text('1234567890'),
          findsOneWidget,
          reason: 'input "$input"',
        );
      }
    });

    testWidgets('EC-02 — letters are kept, some banks issue them', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(accountField(), 'VNM-0012 345');
      await tester.pump();

      expect(find.text('VNM0012345'), findsOneWidget);
    });
  });

  group('EC-03 — chưa chọn ngân hàng', () {
    testWidgets('refuses to save and says why', (tester) async {
      await pump(tester);

      await tester.enterText(accountField(), '1234567890');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      // The message names the consequence rather than the rule. "Bắt buộc" does
      // not tell someone what a bank is for on this screen.
      expect(
        find.text('Thiếu ngân hàng thì không sinh được mã QR'),
        findsOneWidget,
      );
      verifyNever(() => repo.save(any()));
    });
  });

  group('EC-04 — tên chủ tài khoản có dấu', () {
    testWidgets('diacritics are kept exactly as typed', (tester) async {
      // Folding for the QR happens where the QR is built. Nobody is asked to
      // type "Pham Dinh Tho" because a payload cannot carry dấu.
      await pump(tester);

      await tester.enterText(holderField(), 'Phạm Đình Thọ');
      await tester.pump();

      expect(find.text('Phạm Đình Thọ'), findsOneWidget);
    });
  });

  group('AF-02 — sửa tài khoản đã khai', () {
    const existing = PayeeAccount(
      bankBin: '970436',
      accountNumber: '1234567890',
      holderName: 'Phạm Đình Thọ',
    );

    testWidgets('prefills every field and titles itself as an edit', (
      tester,
    ) async {
      await pump(tester, settings: const AppSettings(payee: existing));

      expect(find.text('Sửa tài khoản nhận tiền'), findsOneWidget);
      expect(find.text('Vietcombank'), findsOneWidget);
      expect(find.text('1234567890'), findsOneWidget);
      expect(find.text('Phạm Đình Thọ'), findsOneWidget);
    });

    testWidgets('saving replaces the one account, never adds a second', (
      tester,
    ) async {
      await pump(tester, settings: const AppSettings(payee: existing));

      await tester.enterText(accountField(), '9998887776');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      // One account, the new number. `AppSettings.payee` is a single nullable
      // field precisely so "a second account" is not representable.
      expect(saved?.payee?.accountNumber, '9998887776');
      expect(saved?.payee?.bankBin, '970436');
      verify(() => repo.save(any())).called(1);

      // Drains the success toast. `pumpAndSettle` does not: a SnackBar's
      // dismissal is a plain `Timer`, not an animation, and the harness fails
      // any test that ends with one outstanding.
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
