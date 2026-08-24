import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/notifications/reminder_service.dart';
import 'package:so_ghi_no/data/repositories/settings_repository.dart';
import 'package:so_ghi_no/features/settings/widgets/reminder_section.dart';
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:so_ghi_no/utils/reminder_schedule.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockReminderService extends Mock implements ReminderService {}

/// `BR-41`, mostly — the branch where the user says no.
///
/// It is the branch most likely to be written wrong, because the happy path is
/// obvious and refusal is easy to treat as an error. It is not an error: the app
/// works completely without notifications, so a refusal has to leave **no trace**
/// — switch off, nothing scheduled, and no second ask.
void main() {
  late MockSettingsRepository repo;
  late MockReminderService service;
  AppSettings? saved;

  setUpAll(() => registerFallbackValue(const AppSettings()));

  setUp(() {
    saved = null;
    repo = MockSettingsRepository();
    service = MockReminderService();

    when(() => repo.load()).thenAnswer((_) async => const AppSettings());
    when(() => repo.save(any())).thenAnswer((invocation) async {
      saved = invocation.positionalArguments.first as AppSettings;
    });
    when(() => service.cancelAll()).thenAnswer((_) async {});
    when(() => service.sync(any())).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester, {
    AppSettings settings = const AppSettings(),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repo),
          reminderServiceProvider.overrideWithValue(service),
          // Kept empty so the section is tested on its own; what the plan
          // contains is `reminder_schedule_test.dart`'s job.
          reminderPlanProvider.overrideWithValue(const <ReminderSlot>[]),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: ReminderSection(settings: settings)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('bật — đường thuận', () {
    testWidgets('asks for permission and saves when granted', (tester) async {
      when(() => service.requestPermission()).thenAnswer((_) async => true);

      await pump(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      verify(() => service.requestPermission()).called(1);
      expect(saved?.remindersEnabled, isTrue);
    });

    testWidgets('does not schedule anything itself', (tester) async {
      // Saving is the whole action: `reminderPlanProvider` watches the setting
      // and the listener at the app root does the platform call. A section that
      // also scheduled would be a second path to the same state, and the two
      // could disagree.
      when(() => service.requestPermission()).thenAnswer((_) async => true);

      await pump(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      verifyNever(() => service.sync(any()));
    });
  });

  group('BR-41 — bị từ chối quyền', () {
    testWidgets('AC-RMD-01-09 — the switch stays OFF and nothing is saved', (
      tester,
    ) async {
      when(() => service.requestPermission()).thenAnswer((_) async => false);

      await pump(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      // No trace: nothing written, so nothing claims the feature is on.
      verifyNever(() => repo.save(any()));
      expect(saved, isNull);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      // Drains the toast this branch shows; a SnackBar's dismissal is a plain
      // `Timer`, which `pumpAndSettle` does not flush.
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('says why, and says the in-app warnings still work', (
      tester,
    ) async {
      // The second half matters as much as the first: a user who refuses should
      // not be left thinking they have lost the deadline feature.
      when(() => service.requestPermission()).thenAnswer((_) async => false);

      await pump(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(find.textContaining('Cần quyền thông báo'), findsOneWidget);
      expect(find.textContaining('vẫn hoạt động'), findsOneWidget);

      // Drains the toast timer — a SnackBar dismissal is a plain `Timer`, which
      // `pumpAndSettle` does not flush.
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('never asks a second time by itself', (tester) async {
      when(() => service.requestPermission()).thenAnswer((_) async => false);

      await pump(tester);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));

      // One tap, one prompt. Re-prompting on rebuild is the failure mode this
      // guards: the section rebuilds constantly, and a prompt in `build` would
      // hammer the user.
      verify(() => service.requestPermission()).called(1);
    });
  });

  group('AF-01 — tắt', () {
    testWidgets('AC-RMD-01-10 — saves off and cancels everything', (
      tester,
    ) async {
      await pump(tester, settings: const AppSettings(remindersEnabled: true));

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(saved?.remindersEnabled, isFalse);
      verify(() => service.cancelAll()).called(1);
      // Turning off must not ask for anything.
      verifyNever(() => service.requestPermission());
    });
  });

  group('nội dung', () {
    testWidgets('states both moments and the no-nagging rule', (tester) async {
      await pump(tester);

      expect(find.textContaining('trước 7 ngày'), findsOneWidget);
      // `BR-39` said out loud, so the user knows silence after a due date is
      // deliberate rather than broken.
      expect(
        find.textContaining('Không nhắc lại sau khi đã quá hạn'),
        findsOneWidget,
      );
    });

    testWidgets('says so when it is on but has nothing to schedule', (
      tester,
    ) async {
      // A switch that is on with an empty plan is otherwise a promise with
      // nothing behind it — the user waits for a notification that cannot come.
      await pump(tester, settings: const AppSettings(remindersEnabled: true));

      expect(find.textContaining('Chưa có lịch nhắc nào'), findsOneWidget);
    });
  });

  group('AC-RMD-01-12 — công tắc là cài đặt, không phải trạng thái tạm', () {
    test('round-trips through the settings rows', () {
      // Unlike the ledger filter (`BR-35`), this survives a restart: it is the
      // user's choice, not a slice they happen to be looking at.
      const on = AppSettings(remindersEnabled: true);
      expect(AppSettings.fromRows(on.toRows()).remindersEnabled, isTrue);

      const off = AppSettings();
      expect(AppSettings.fromRows(off.toRows()).remindersEnabled, isFalse);
    });

    test('a book written before this feature reads as off', () {
      // No key at all — every book saved before `BF-RMD-01` existed.
      expect(AppSettings.fromRows(const {}).remindersEnabled, isFalse);
    });

    test('a corrupt value fails closed', () {
      // Silence beats surprise alarms: anything that is not the literal 'true'
      // is off.
      for (final value in ['', 'True', '1', 'yes', 'null']) {
        expect(
          AppSettings.fromRows({
            AppSettings.keyRemindersEnabled: value,
          }).remindersEnabled,
          isFalse,
          reason: '"$value"',
        );
      }
    });
  });
}
