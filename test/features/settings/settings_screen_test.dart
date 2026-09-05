import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/features/settings/settings_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// `AC-SET-01-01`/`-02`/`-03` (giao diện) và `AC-SET-01-05` (dữ liệu ở đâu).
///
/// Nhóm *Giao diện* đã hoạt động trước lát cắt này; các test ở đây **khoá** hành
/// vi đó lại chứ không dựng lại nó. `_OfflineNotice` cũng vậy: câu chữ đã đúng,
/// nhưng chưa có gì giữ nó — và đó là câu duy nhất trong app nói ra rủi ro người
/// dùng đang gánh một mình (`BR-24`).
void main() {
  late MockSettingsRepository repo;

  setUpAll(() => registerFallbackValue(const AppSettings()));

  setUp(() => repo = MockSettingsRepository());

  Future<void> pump(
    WidgetTester tester, {
    AppSettings settings = const AppSettings(),
    bool dark = false,
    bool settle = true,
  }) async {
    // Cao hơn 600px mặc định: `ListView` không dựng widget ngoài viewport, và
    // nhóm *Dữ liệu* nằm dưới cùng màn hình.
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          // AppTheme thật: các widget ở màn hình này đọc `context.colors`, một
          // `MaterialApp()` trần thiếu ThemeExtension đó và sẽ throw.
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: const SettingsScreen(),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> pumpLoaded(
    WidgetTester tester, {
    AppSettings settings = const AppSettings(),
    bool dark = false,
  }) {
    when(() => repo.load()).thenAnswer((_) async => settings);
    return pump(tester, settings: settings, dark: dark);
  }

  Future<void> drainToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  /// Nội dung dạng chữ của mọi `Text` trên màn hình, kể cả `Text.rich`.
  Iterable<String> allText(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '');

  group('thông tin về dữ liệu — REQ-5, AC-SET-01-05, BR-24', () {
    testWidgets('nêu CẢ HAI mệnh đề, trong cùng một đoạn', (tester) async {
      await pumpLoaded(tester);

      // Một mệnh đề mà thiếu mệnh đề kia là một nửa sự thật: "chỉ nằm trên máy
      // này" nghe như một tính năng bảo mật, và người dùng ghi 200 khoản nợ vào
      // đây mà không biết mất máy là mất sạch. Chưa có xuất dữ liệu ở v1.0
      // (BF-EXP-01 là v1.2), nên câu cảnh báo này là toàn bộ thứ họ được biết.
      final notice = allText(
        tester,
      ).where((s) => s.contains('chỉ nằm trên máy này')).toList();
      expect(notice, hasLength(1));
      expect(notice.single, contains('mất máy là mất sổ'));
    });

    testWidgets('không hứa hẹn đồng bộ hay tài khoản', (tester) async {
      await pumpLoaded(tester);

      final notice = allText(
        tester,
      ).firstWhere((s) => s.contains('chỉ nằm trên máy này'));
      expect(notice, contains('không đồng bộ'));
      expect(notice, contains('Không có tài khoản'));
    });

    testWidgets('nói rõ mỗi file xuất là một BẢN CHỤP, không hứa audit trail', (
      tester,
    ) async {
      await pumpLoaded(tester);

      // Không có lịch sử sửa ở đâu trong app (review 2026-08-29, F-009), nên
      // file xuất cũ là bản ghi duy nhất của "sổ đã nói gì trước khi sửa".
      // Câu này phải nói đúng chừng đó — "bản chụp" — và không được tự xưng là
      // bằng chứng hay nhật ký kiểm toán.
      final subtitle = allText(
        tester,
      ).where((s) => s.contains('bản chụp')).toList();
      expect(subtitle, hasLength(1));
      expect(subtitle.single, contains('không lưu lịch sử sửa'));
      expect(subtitle.single, isNot(contains('kiểm toán')));
      expect(subtitle.single, isNot(contains('bằng chứng')));
    });
  });

  group('bố cục các nhóm — REQ-1', () {
    testWidgets('ba nhóm: Giao diện, Đơn vị tiền, Dữ liệu', (tester) async {
      await pumpLoaded(tester);

      for (final header in ['Giao diện', 'Đơn vị tiền', 'Dữ liệu']) {
        expect(find.text(header), findsOneWidget, reason: header);
      }
    });
  });

  group('giao diện — AC-SET-01-01, -02, -03', () {
    testWidgets('mặc định là "theo hệ thống" (AC-SET-01-03)', (tester) async {
      await pumpLoaded(tester);

      final group = tester.widget<RadioGroup<ThemeMode>>(
        find.byType(RadioGroup<ThemeMode>),
      );
      expect(group.groupValue, ThemeMode.system);
      expect(find.text('Theo hệ thống'), findsOneWidget);
      expect(find.text('Sáng'), findsOneWidget);
      expect(find.text('Tối'), findsOneWidget);
    });

    testWidgets('chọn "Tối" thì ghi ngay và GIỮ NGUYÊN đơn vị tiền', (
      tester,
    ) async {
      when(() => repo.save(any())).thenAnswer((_) async {});
      await pumpLoaded(
        tester,
        settings: const AppSettings(currencyCode: 'USD'),
      );

      await tester.tap(find.text('Tối'));
      await tester.pumpAndSettle();

      // Một đường ghi duy nhất (`save` + `copyWith`), nên đổi theme không được
      // ném mất cài đặt đơn vị tiền — và ngược lại.
      verify(
        () => repo.save(
          const AppSettings(themeMode: ThemeMode.dark, currencyCode: 'USD'),
        ),
      ).called(1);
      final group = tester.widget<RadioGroup<ThemeMode>>(
        find.byType(RadioGroup<ThemeMode>),
      );
      expect(group.groupValue, ThemeMode.dark);
    });

    testWidgets('đọc lên đúng giá trị đã lưu (AC-SET-01-02)', (tester) async {
      await pumpLoaded(
        tester,
        settings: const AppSettings(themeMode: ThemeMode.light),
      );

      final group = tester.widget<RadioGroup<ThemeMode>>(
        find.byType(RadioGroup<ThemeMode>),
      );
      expect(group.groupValue, ThemeMode.light);
    });

    testWidgets('ghi thất bại thì báo lỗi và giữ giá trị cũ', (tester) async {
      when(() => repo.save(any())).thenThrow(Exception('db locked'));
      await pumpLoaded(tester);

      await tester.tap(find.text('Sáng'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Không lưu được cài đặt'), findsOneWidget);
      final group = tester.widget<RadioGroup<ThemeMode>>(
        find.byType(RadioGroup<ThemeMode>),
      );
      expect(group.groupValue, ThemeMode.system);
      await drainToast(tester);
    });
  });

  group('trạng thái tải', () {
    testWidgets(
      'đang đọc cài đặt thì hiện spinner, không hiện màn hình trống',
      (tester) async {
        final gate = Completer<AppSettings>();
        when(() => repo.load()).thenAnswer((_) => gate.future);

        await pump(tester, settle: false);

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        gate.complete(const AppSettings());
        await tester.pumpAndSettle();
        expect(find.text('Đơn vị tiền'), findsOneWidget);
      },
    );

    testWidgets('đọc lỗi thì nói ra, không hiện màn hình trắng', (
      tester,
    ) async {
      when(() => repo.load()).thenThrow(Exception('corrupt row'));

      await pump(tester);

      expect(find.textContaining('Không đọc được cài đặt'), findsOneWidget);
    });
  });

  group('dark mode', () {
    testWidgets('cả màn hình render được ở giao diện tối', (tester) async {
      await pumpLoaded(tester, dark: true);

      expect(find.text('Cài đặt'), findsOneWidget);
      expect(
        allText(tester).where((s) => s.contains('mất máy là mất sổ')),
        hasLength(1),
      );
    });
  });
}
