import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (kIsWeb || _initialized) return;
    tz.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<void> scheduleDueReminder({
    required int personId,
    required String personName,
    required DateTime dueDate,
    required String amountText,
    required bool isReceivable,
  }) async {
    if (kIsWeb) return;
    try {
      await init();
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();

      final target = DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
      if (target.isBefore(DateTime.now())) return;

      final scheduled = tz.TZDateTime.from(target, tz.local);
      final body = isReceivable
          ? 'Reminder: $personName owes you $amountText today.'
          : 'Reminder: You owe $personName $amountText today.';

      await _plugin.zonedSchedule(
        id: personId,
        title: 'Due Date Reminder',
        body: body,
        scheduledDate: scheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'due_reminders',
            'Due Date Reminders',
            channelDescription: 'Reminders for money lent or borrowed',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Notifications are strictly optional; never block saving a transaction.
    }
  }

  Future<void> scheduleDailyCheckIn({
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    try {
      await init();
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();

      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        id: 99001,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_checkin',
            'Daily Money Check-in',
            channelDescription: 'Friendly daily check-in reminder',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Optional notification permission; never block onboarding or settings.
    }
  }

  Future<void> cancelDailyCheckIn() async {
    if (kIsWeb) return;
    try {
      await init();
      await _plugin.cancel(id: 99001);
    } catch (_) {}
  }
}
