import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/db/app_database.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/features/settings/settings_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockSettingsRepository extends Mock implements SettingsRepository {}

/// The **Hiện 4 số sau dấu phẩy** switch (`BF-DEBT-04` `BR-62`): whether interest is
/// shown as whole đồng (the default) or with its exact 4 decimals.
///
/// Four layers, top to bottom: the model, real sqflite, the providers the screens
/// read, and the switch on the Cài đặt screen. Where each screen *uses* it is
/// tested with that screen (`interest_display_test.dart`,
/// `interest_section_test.dart`) — this file is about the setting itself.
void main() {
  group('AppSettings.showInterestDecimals', () {
    test('mặc định TẮT — đồng nguyên', () {
      expect(const AppSettings().showInterestDecimals, isFalse);
      expect(AppSettings.fromRows(const {}).showInterestDecimals, isFalse);
    });

    test(
      'chỉ chữ "true" mới là BẬT; mọi thứ khác đọc ra TẮT (đóng khi hỏng)',
      () {
        const key = AppSettings.keyShowInterestDecimals;
        expect(
          AppSettings.fromRows({key: 'true'}).showInterestDecimals,
          isTrue,
        );
        for (final bad in <String?>['false', 'yes', '1', '', 'TRUE', null]) {
          expect(
            AppSettings.fromRows({key: bad}).showInterestDecimals,
            isFalse,
            reason: '$bad',
          );
        }
      },
    );

    test('toRows ghi khoá, khứ hồi qua fromRows giữ nguyên cả hai giá trị', () {
      for (final on in [true, false]) {
        final rows = AppSettings(showInterestDecimals: on).toRows();
        expect(rows[AppSettings.keyShowInterestDecimals], '$on');
        expect(AppSettings.fromRows(rows).showInterestDecimals, on);
      }
    });

    test('không kéo theo cài đặt khác: đổi một cái, các cái kia đứng yên', () {
      const before = AppSettings(
        themeMode: ThemeMode.dark,
        currencyCode: 'USD',
      );
      final after = before.copyWith(showInterestDecimals: true);

      expect(after.themeMode, ThemeMode.dark);
      expect(after.currencyCode, 'USD');
      expect(after.remindersEnabled, isFalse);
    });
  });

  group('lưu qua sqflite thật', () {
    late AppDatabase db;
    late SettingsRepository repo;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() {
      db = AppDatabase(path: inMemoryDatabasePath);
      repo = SettingsRepository(db);
    });

    tearDown(() => db.close());

    test('bảng rỗng (cài đặt cũ, chưa từng có công tắc): TẮT', () async {
      expect((await repo.load()).showInterestDecimals, isFalse);
    });

    test('bật rồi tắt lại đều được nhớ, và không nhân thêm dòng', () async {
      await repo.save(const AppSettings(showInterestDecimals: true));
      expect((await repo.load()).showInterestDecimals, isTrue);

      await repo.save(const AppSettings());
      expect((await repo.load()).showInterestDecimals, isFalse);

      final rows = await (await db.database).query(
        'settings',
        where: 'key = ?',
        whereArgs: [AppSettings.keyShowInterestDecimals],
      );
      expect(rows, hasLength(1));
    });
  });

  group('provider', () {
    late _MockSettingsRepository repo;

    setUpAll(() => registerFallbackValue(const AppSettings()));

    setUp(() {
      repo = _MockSettingsRepository();
      when(() => repo.save(any())).thenAnswer((_) async {});
    });

    Future<ProviderContainer> container(AppSettings settings) async {
      when(() => repo.load()).thenAnswer((_) async => settings);
      final c = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await c.read(settingsProvider.future);
      return c;
    }

    test('showInterestDecimalsProvider theo cài đặt đã nạp', () async {
      expect(
        (await container(
          const AppSettings(),
        )).read(showInterestDecimalsProvider),
        isFalse,
      );
      expect(
        (await container(
          const AppSettings(showInterestDecimals: true),
        )).read(showInterestDecimalsProvider),
        isTrue,
      );
    });

    test('cài đặt chưa nạp xong: TẮT, không phải vòng xoay', () {
      when(
        () => repo.load(),
      ).thenAnswer((_) async => const AppSettings(showInterestDecimals: true));
      final c = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);

      // Chưa await gì cả: một khung hình đồng nguyên rẻ hơn một màn chờ.
      expect(c.read(showInterestDecimalsProvider), isFalse);
    });

    test(
      'interestRoundedProvider BẮT ĐẦU từ công tắc: TẮT → làm tròn, BẬT → 4 số',
      () async {
        final off = await container(const AppSettings());
        off.listen(interestRoundedProvider, (_, _) {});
        expect(off.read(interestRoundedProvider), isTrue);

        final on = await container(
          const AppSettings(showInterestDecimals: true),
        );
        on.listen(interestRoundedProvider, (_, _) {});
        expect(on.read(interestRoundedProvider), isFalse);
      },
    );

    test(
      'chip Làm tròn lật riêng cho màn này, không đụng vào cài đặt',
      () async {
        final c = await container(const AppSettings());
        c.listen(interestRoundedProvider, (_, _) {});

        c.read(interestRoundedProvider.notifier).state = false;

        expect(c.read(interestRoundedProvider), isFalse);
        expect(c.read(showInterestDecimalsProvider), isFalse);
        verifyNever(() => repo.save(any()));
      },
    );

    test('đổi công tắc thì chip về đúng theo công tắc mới', () async {
      final c = await container(const AppSettings());
      c.listen(interestRoundedProvider, (_, _) {});
      c.read(interestRoundedProvider.notifier).state = false; // chip lật tạm

      await c
          .read(settingsProvider.notifier)
          .save(const AppSettings(showInterestDecimals: true));

      expect(c.read(showInterestDecimalsProvider), isTrue);
      expect(
        c.read(interestRoundedProvider),
        isFalse,
        reason: 'BẬT = hiện 4 số',
      );
    });
  });

  group('công tắc trên màn Cài đặt', () {
    late _MockSettingsRepository repo;

    setUpAll(() => registerFallbackValue(const AppSettings()));

    setUp(() => repo = _MockSettingsRepository());

    Future<void> pump(
      WidgetTester tester, {
      AppSettings settings = const AppSettings(),
    }) async {
      when(() => repo.load()).thenAnswer((_) async => settings);
      when(() => repo.save(any())).thenAnswer((_) async {});
      tester.view.physicalSize = const Size(1000, 2800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final tile = find.byKey(const ValueKey('setting-interest-decimals'));

    bool isOn(WidgetTester tester) => tester.widget<SwitchListTile>(tile).value;

    testWidgets(
      'có mục "Hiển thị lãi", mặc định TẮT, nói rõ chỉ đổi cách hiển thị',
      (tester) async {
        await pump(tester);

        expect(find.text('Hiển thị lãi'), findsOneWidget);
        expect(find.text('Hiện 4 số sau dấu phẩy'), findsOneWidget);
        expect(isOn(tester), isFalse);
        expect(
          find.textContaining('số tiền tính và tất toán không đổi'),
          findsOneWidget,
        );
      },
    );

    testWidgets('mở lên đúng theo cài đặt đã lưu', (tester) async {
      await pump(
        tester,
        settings: const AppSettings(showInterestDecimals: true),
      );

      expect(isOn(tester), isTrue);
    });

    testWidgets(
      'bật: LƯU cài đặt với công tắc bật, giữ nguyên các cài đặt khác',
      (tester) async {
        await pump(
          tester,
          settings: const AppSettings(
            themeMode: ThemeMode.dark,
            currencyCode: 'USD',
          ),
        );

        await tester.tap(tile);
        await tester.pumpAndSettle();

        final saved =
            verify(() => repo.save(captureAny())).captured.single
                as AppSettings;
        expect(saved.showInterestDecimals, isTrue);
        expect(saved.themeMode, ThemeMode.dark);
        expect(saved.currencyCode, 'USD');
        expect(isOn(tester), isTrue);
      },
    );

    testWidgets('tắt lại: lưu công tắc tắt', (tester) async {
      await pump(
        tester,
        settings: const AppSettings(showInterestDecimals: true),
      );

      await tester.tap(tile);
      await tester.pumpAndSettle();

      final saved =
          verify(() => repo.save(captureAny())).captured.single as AppSettings;
      expect(saved.showInterestDecimals, isFalse);
      expect(isOn(tester), isFalse);
    });

    testWidgets('lưu hỏng: công tắc KHÔNG nhảy, có báo lỗi (Rule 9)', (
      tester,
    ) async {
      await pump(tester);
      when(() => repo.save(any())).thenThrow(Exception('đĩa đầy'));

      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(find.textContaining('Không lưu được cài đặt'), findsOneWidget);
      expect(isOn(tester), isFalse, reason: 'không nói dối là đã bật');
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('dark mode render được', (tester) async {
      when(() => repo.load()).thenAnswer((_) async => const AppSettings());
      tester.view.physicalSize = const Size(1000, 2800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(tile, findsOneWidget);
    });
  });
}
