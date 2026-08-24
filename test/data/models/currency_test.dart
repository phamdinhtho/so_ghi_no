import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/core/widgets/money_text.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/currency.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// Every expected money string here is built from `money_chars.dart`, never
/// typed. The separator before the currency symbol is U+00A0 and is
/// indistinguishable from a space on screen — an earlier version of this file
/// had hand-written literals that passed purely because the invisible character
/// happened to be right, which is not a property worth relying on.
void main() {
  group('Currency.fromCode', () {
    test('nhận đúng mọi mã đã khai', () {
      for (final currency in Currency.values) {
        expect(Currency.fromCode(currency.code), currency);
      }
    });

    test('mã lạ rơi về VND, KHÔNG throw (EC-03)', () {
      // Khác `DebtDirection.fromStorage` — và sự khác nhau là có chủ ý. Một
      // `direction` lạ là dữ liệu nghiệp vụ hỏng, phải nổ trước khi ai đó tính
      // tiền trên nó. Một `currency_code` lạ chỉ là cái nhãn không đọc được;
      // throw ở đây làm MỌI số tiền trong sổ biến mất sau một lỗi.
      expect(Currency.fromCode('XYZ'), Currency.vnd);
      expect(Currency.fromCode(''), Currency.vnd);
    });

    test('null rơi về VND', () {
      expect(Currency.fromCode(null), Currency.vnd);
    });

    test('fallback là VND', () {
      expect(Currency.fallback, Currency.vnd);
    });

    test('mọi mã và ký hiệu là duy nhất', () {
      expect(
        Currency.values.map((c) => c.code).toSet(),
        hasLength(Currency.values.length),
      );
      expect(
        Currency.values.map((c) => c.symbol).toSet(),
        hasLength(Currency.values.length),
      );
    });
  });

  group('currencySymbolProvider', () {
    late MockSettingsRepository repo;

    ProviderContainer containerWith(String code) {
      when(
        () => repo.load(),
      ).thenAnswer((_) async => AppSettings(currencyCode: code));
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      return container;
    }

    setUp(() => repo = MockSettingsRepository());

    test('chưa tải xong thì trả ký hiệu mặc định, không phải chuỗi rỗng', () {
      // Một frame hiện ký hiệu mặc định tốt hơn một spinner ở giữa một dòng số
      // tiền — cùng lý lẽ với `themeMode` trong app.dart.
      final c = containerWith('USD');
      expect(c.read(currencySymbolProvider), Currency.fallback.symbol);
    });

    test('theo cài đặt sau khi tải', () async {
      final c = containerWith('USD');
      await c.read(settingsProvider.future);
      expect(c.read(currencySymbolProvider), Currency.usd.symbol);
    });

    test('mã lạ trong DB vẫn cho ký hiệu dùng được', () async {
      final c = containerWith('XYZ');
      await c.read(settingsProvider.future);
      expect(c.read(currencySymbolProvider), Currency.fallback.symbol);
    });
  });

  group('ký hiệu lan tới MoneyText', () {
    Future<void> pumpAmount(
      WidgetTester tester,
      int amount,
      String symbol, {
      bool signed = false,
    }) {
      return tester.pumpWidget(
        ProviderScope(
          overrides: [currencySymbolProvider.overrideWithValue(symbol)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: MoneyText(amount: amount, signed: signed),
            ),
          ),
        ),
      );
    }

    testWidgets('đổi ký hiệu KHÔNG quy đổi con số (BR-04)', (tester) async {
      // 1.000.000 đ đổi sang USD phải vẫn là 1.000.000, không phải ~40. Đây là
      // ranh giới của BR-04: cài đặt này đổi NHÃN, không đổi tiền.
      for (final currency in Currency.values) {
        await pumpAmount(tester, 1000000, currency.symbol);
        expect(
          find.text(moneyWith('1.000.000', currency.symbol)),
          findsOneWidget,
          reason: currency.code,
        );
      }
    });

    testWidgets('ký hiệu áp cả cho số có dấu', (tester) async {
      await pumpAmount(tester, -600000, Currency.usd.symbol, signed: true);
      expect(
        find.text(minus + moneyWith('600.000', Currency.usd.symbol)),
        findsOneWidget,
      );
    });
  });
}
