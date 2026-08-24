import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../utils/reminder_schedule.dart';

/// The platform side of `BF-RMD-01`, kept as thin as it can be.
///
/// Every decision lives in `planReminders`; this class only asks the OS to make
/// reality match that list. That split is why the feature's rules are covered by
/// plain unit tests and this file needs a device to exercise at all.
///
/// ## Inexact on purpose
///
/// Schedules use [AndroidScheduleMode.inexactAllowWhileIdle], so a reminder can
/// land minutes — occasionally tens of minutes — off eight o'clock. The trade is
/// deliberate: exact scheduling needs `SCHEDULE_EXACT_ALARM`, a permission Google
/// Play restricts to alarm clocks, timers and calendar events. A debt reminder is
/// none of those, and asking for a restricted permission to be punctual about a
/// nudge is wrong on both the technical and the policy side.
class ReminderService {
  ReminderService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  /// Channel the reminders land in. One channel, so the user can mute exactly
  /// this and nothing else from the OS settings.
  static const _channel = AndroidNotificationChannel(
    'debt_due_reminders',
    'Nhắc hạn trả nợ',
    description:
        'Nhắc trước 7 ngày và đúng ngày tới hạn. Không nhắc lại sau khi đã '
        'quá hạn.',
    importance: Importance.defaultImportance,
  );

  /// Loads the timezone database and initialises the plugin, once.
  ///
  /// The timezone step is not optional: `zonedSchedule` needs a `TZDateTime`, and
  /// resolving 08:00 against the **device's** zone is what makes `EC-09` work —
  /// fly somewhere else and the reminder still arrives at eight in the morning
  /// where you actually are.
  Future<void> _ensureReady() async {
    if (_ready) return;

    tz_data.initializeTimeZones();
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    await _android?.createNotificationChannel(_channel);
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Asks the OS for permission, returning whether it was granted.
  ///
  /// `BR-41` — the caller turns the switch back off on `false` and never asks
  /// again. Re-asking for a permission somebody has already refused is the
  /// fastest way an app spends its goodwill, and here it would also be pointless:
  /// `BF-DEBT-03` already shows every deadline inside the app.
  Future<bool> requestPermission() async {
    await _ensureReady();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  /// Makes the pending notifications match [slots] exactly.
  ///
  /// Cancel-then-schedule rather than a diff. It is a handful of platform calls
  /// either way, and it makes `BR-40` structural instead of something to
  /// remember: a debt that has been settled, deleted, or had its date changed
  /// simply is not in the new list, so its reminder cannot survive. A diff would
  /// need every one of those cases handled by hand, and the one that got missed
  /// would be a notification chasing money already paid.
  Future<void> sync(List<ReminderSlot> slots) async {
    await _ensureReady();
    await _plugin.cancelAll();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'debt_due_reminders',
        'Nhắc hạn trả nợ',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    for (final slot in slots) {
      await _plugin.zonedSchedule(
        id: slot.id,
        title: slot.title,
        body: slot.body,
        scheduledDate: tz.TZDateTime.from(slot.when, tz.local),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  /// Drops every pending reminder — `AF-01` and `AF-02`.
  ///
  /// No "keep a few just in case": the switch being off has to mean nothing is
  /// pending, or the user turns it off and still gets woken up tomorrow.
  Future<void> cancelAll() async {
    await _ensureReady();
    await _plugin.cancelAll();
  }
}
