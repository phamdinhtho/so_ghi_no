import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/currency.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/features/settings/settings_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// `AC-SET-01-04` / `EC-01` — đổi đơn vị tiền đổi **nhãn**, và người dùng phải
/// biết điều đó trước khi đổi.
///
/// Mọi chuỗi số tiền mong đợi dựng bằng helper ở `test/support/money_chars.dart`
/// và mọi nhãn đơn vị dựng từ chính `Currency`. Không viết ký tự thật: khoảng
/// trắng trước ký hiệu là U+00A0, trông y hệt space, nên một literal viết tay
/// tạo ra fail mà diff như đang so hai chuỗi giống nhau. Riêng `$` còn là lỗi
/// biên dịch nếu viết trần trong Dart.
void main() {
  late MockSettingsRepository repo;

  setUpAll(() => registerFallbackValue(const AppSettings()));

  setUp(() => repo = MockSettingsRepository());

  /// Nhãn của một hàng radio, dựng từ enum thay vì gõ lại.
  String rowLabel(Currency currency) =>
      '${currency.label} (${currency.symbol})';

  Future<void> pump(
    WidgetTester tester, {
    AppSettings settings = const AppSettings(),
    bool dark = false,
  }) async {
    when(() => repo.load()).thenAnswer((_) async => settings);

    // Màn hình cao hơn mặc định 600px để cả nhóm *Đơn vị tiền* nằm trong
    // viewport: `ListView` không dựng widget ngoài vùng thấy được, nên một test
    // không cuộn sẽ "không tìm thấy" widget vẫn đang tồn tại.
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          // AppTheme thật, không MaterialApp trần: các widget ở đây đọc
          // AppSemanticColors qua `context.colors`, và thiếu ThemeExtension đó
          // thì build throw.
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  Currency groupValue(WidgetTester tester) => tester
      .widget<RadioGroup<Currency>>(find.byType(RadioGroup<Currency>))
      .groupValue!;

  group('danh sách đơn vị — REQ-1', () {
    testWidgets('mỗi đơn vị hiện cả tên và ký hiệu', (tester) async {
      await pump(tester);

      for (final currency in Currency.values) {
        expect(
          find.text(rowLabel(currency)),
          findsOneWidget,
          reason: currency.code,
        );
      }
    });

    testWidgets('đơn vị đang dùng được chọn sẵn', (tester) async {
      await pump(tester, settings: const AppSettings(currencyCode: 'EUR'));

      expect(groupValue(tester), Currency.eur);
    });

    testWidgets(
      'mã lạ trong DB hiện đơn vị mặc định, màn hình vẫn mở (EC-03)',
      (tester) async {
        await pump(tester, settings: const AppSettings(currencyCode: 'BTC'));

        expect(groupValue(tester), Currency.fallback);
        expect(find.text(rowLabel(Currency.fallback)), findsOneWidget);
      },
    );
  });

  group('ghi chú thường trực — REQ-1.1', () {
    testWidgets('nói rõ không quy đổi tỷ giá, không cần mở dialog', (
      tester,
    ) async {
      await pump(tester);

      // Chưa chạm vào gì cả: thông tin phải có sẵn trên màn hình.
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('chỉ đổi nhãn hiển thị'), findsOneWidget);
      expect(
        find.textContaining('không được quy đổi theo tỷ giá'),
        findsOneWidget,
      );
    });
  });

  group('xác nhận trước khi đổi — REQ-2, EC-01', () {
    testWidgets('chọn đơn vị khác thì hiện xác nhận và CHƯA ghi gì', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text(rowLabel(Currency.usd)));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      // Điều quan trọng nhất của cả lát cắt: cảnh báo phải đến TRƯỚC khi ghi.
      verifyNever(() => repo.save(any()));
    });

    testWidgets('xác nhận nêu cùng một con số ở hai ký hiệu, không tỷ giá', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text(rowLabel(Currency.usd)));
      await tester.pumpAndSettle();

      // 1.000.000 đ và 1.000.000 $ — cùng con số, chỉ khác ký hiệu (BR-04).
      // Nếu ở đây có phép quy đổi thì con số thứ hai sẽ không còn là 1.000.000.
      expect(
        find.textContaining(moneyWith('1.000.000', Currency.vnd.symbol)),
        findsOneWidget,
      );
      expect(
        find.textContaining(moneyWith('1.000.000', Currency.usd.symbol)),
        findsOneWidget,
      );
      expect(find.textContaining('KHÔNG được quy đổi'), findsOneWidget);
      expect(find.text('Đổi nhãn'), findsOneWidget);
      expect(find.text('Huỷ'), findsOneWidget);
    });

    testWidgets('bấm "Đổi nhãn" thì ghi đúng mã mới và giữ nguyên theme', (
      tester,
    ) async {
      when(() => repo.save(any())).thenAnswer((_) async {});
      await pump(
        tester,
        settings: const AppSettings(themeMode: ThemeMode.dark),
      );

      await tester.tap(find.text(rowLabel(Currency.usd)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đổi nhãn'));
      await tester.pumpAndSettle();

      // `save(copyWith(...))` — một đường ghi duy nhất, nên cài đặt kia không
      // được rơi mất khi đổi cài đặt này.
      verify(
        () => repo.save(
          const AppSettings(themeMode: ThemeMode.dark, currencyCode: 'USD'),
        ),
      ).called(1);
      expect(groupValue(tester), Currency.usd);
    });
  });

  group('huỷ và chọn lại chính nó — REQ-2.1, REQ-2.2', () {
    testWidgets('"Huỷ" thì không ghi gì và radio giữ đơn vị cũ', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text(rowLabel(Currency.jpy)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();

      verifyNever(() => repo.save(any()));
      expect(groupValue(tester), Currency.vnd);
    });

    testWidgets('dismiss dialog cũng như huỷ — không ghi gì', (tester) async {
      await pump(tester);

      await tester.tap(find.text(rowLabel(Currency.jpy)));
      await tester.pumpAndSettle();
      // Barrier tap = dismiss; `showCurrencyChangeConfirm` trả null → false.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      verifyNever(() => repo.save(any()));
      expect(groupValue(tester), Currency.vnd);
    });

    testWidgets('chọn lại đúng đơn vị đang dùng: không dialog, không ghi', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text(rowLabel(Currency.vnd)));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      verifyNever(() => repo.save(any()));
    });

    testWidgets('mã lạ + chọn đơn vị mặc định: vẫn không dialog, không ghi', (
      tester,
    ) async {
      // Radio đang hiển thị VND (fallback), nên tap vào VND không phải một lần
      // "đổi" — so sánh theo chuỗi thô sẽ mở dialog "đổi đ sang đ".
      await pump(tester, settings: const AppSettings(currencyCode: 'BTC'));

      await tester.tap(find.text(rowLabel(Currency.vnd)));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      verifyNever(() => repo.save(any()));
    });
  });

  group('ghi thất bại — REQ-2.3', () {
    testWidgets('hiện lỗi và giữ nguyên đơn vị đang dùng trên màn hình', (
      tester,
    ) async {
      when(() => repo.save(any())).thenThrow(Exception('disk full'));
      await pump(tester);

      await tester.tap(find.text(rowLabel(Currency.usd)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đổi nhãn'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Không lưu được cài đặt'), findsOneWidget);
      // Không cần rollback tay: `groupValue` lấy từ provider, và provider chưa
      // đổi vì `save` throw trước khi gán state.
      expect(groupValue(tester), Currency.vnd);
      await drainToast(tester);
    });
  });

  group('dark mode', () {
    testWidgets('nhóm đơn vị tiền và xác nhận render được ở giao diện tối', (
      tester,
    ) async {
      when(() => repo.save(any())).thenAnswer((_) async {});
      await pump(tester, dark: true);

      expect(find.text(rowLabel(Currency.eur)), findsOneWidget);

      await tester.tap(find.text(rowLabel(Currency.eur)));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(moneyWith('1.000.000', Currency.eur.symbol)),
        findsOneWidget,
      );
      await tester.tap(find.text('Đổi nhãn'));
      await tester.pumpAndSettle();

      expect(groupValue(tester), Currency.eur);
    });
  });
}
