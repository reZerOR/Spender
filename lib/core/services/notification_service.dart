import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationStatus {
  const NotificationStatus({
    required this.notificationsEnabled,
    required this.exactAlarmsEnabled,
    required this.pendingCount,
  });

  final bool notificationsEnabled;
  final bool exactAlarmsEnabled;
  final int pendingCount;
}

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  static const _dueChannelId = 'due_reminders';
  static const _dailyChannelId = 'daily_checkin';
  static const _testChannelId = 'test_notifications';
  static const _notificationIcon = '@drawable/ic_stat_spendar';
  static const _notificationAccentColor = Color(0xFFCC785C);

  NotificationDetails _androidNotificationDetails(
    String channelId,
    String channelName, {
    required String channelDescription,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: _notificationIcon,
        color: _notificationAccentColor,
      ),
    );
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _timeZoneConfigured = false;

  void _configureLocalTimeZone() {
    if (_timeZoneConfigured) return;
    tz.initializeTimeZones();
    final now = DateTime.now();
    final localOffset = now.timeZoneOffset;
    final localAbbrev = now.timeZoneName;

    tz.Location? matched;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      final current = loc.currentTimeZone;
      if (current.offset == localOffset) {
        if (current.abbreviation == localAbbrev ||
            loc.name.contains(localAbbrev)) {
          matched = loc;
          break;
        }
        matched ??= loc;
      }
    }
    if (matched != null) {
      tz.setLocalLocation(matched);
    }
    _timeZoneConfigured = true;
  }

  Future<void> init() async {
    if (kIsWeb || _initialized) return;
    try {
      _configureLocalTimeZone();
      const androidInit = AndroidInitializationSettings(_notificationIcon);
      const settings = InitializationSettings(android: androidInit);
      await _plugin.initialize(settings: settings);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _dailyChannelId,
          'Daily Money Check-in',
          description: 'Friendly daily check-in reminder',
          importance: Importance.high,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _dueChannelId,
          'Due Date Reminders',
          description: 'Reminders for money lent or borrowed',
          importance: Importance.high,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _testChannelId,
          'Test Notifications',
          description: 'Instant verification notifications',
          importance: Importance.high,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Headless / test environments may have no platform implementation.
    }
  }

  Future<bool> _ensurePermission({bool requestIfDenied = true}) async {
    if (kIsWeb) return false;
    await init();
    if (!_initialized) return false;

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return true;

    final alreadyEnabled = await androidPlugin.areNotificationsEnabled();
    if (alreadyEnabled == true) return true;
    if (!requestIfDenied) return false;

    return (await androidPlugin.requestNotificationsPermission()) ?? false;
  }

  Future<AndroidScheduleMode> _resolveScheduleMode({
    bool requestExactIfNeeded = false,
  }) async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
    var canExact = await androidPlugin.canScheduleExactNotifications() ?? false;
    if (!canExact && requestExactIfNeeded) {
      canExact = await androidPlugin.requestExactAlarmsPermission() ?? false;
    }
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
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
      final permitted = await _ensurePermission();
      if (!permitted) return;

      final target = DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
      if (target.isBefore(DateTime.now())) return;

      final scheduled = tz.TZDateTime.from(target, tz.local);
      final body = isReceivable
          ? 'Reminder: $personName owes you $amountText today.'
          : 'Reminder: You owe $personName $amountText today.';
      final scheduleMode = await _resolveScheduleMode();

      await _zonedScheduleWithFallback(
        id: personId,
        title: 'Due Date Reminder',
        body: body,
        scheduledDate: scheduled,
        notificationDetails: _androidNotificationDetails(
          _dueChannelId,
          'Due Date Reminders',
          channelDescription: 'Reminders for money lent or borrowed',
        ),
        preferredMode: scheduleMode,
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
    bool requestPermission = true,
  }) async {
    if (kIsWeb) return;
    try {
      final permitted = await _ensurePermission(
        requestIfDenied: requestPermission,
      );
      if (!permitted) return;

      final nowLocal = DateTime.now();
      var targetLocal = DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
        hour,
        minute,
      );
      if (!targetLocal.isAfter(nowLocal)) {
        targetLocal = targetLocal.add(const Duration(days: 1));
      }
      final scheduled = tz.TZDateTime.from(targetLocal, tz.local);
      final scheduleMode = await _resolveScheduleMode(
        requestExactIfNeeded: requestPermission,
      );

      await _zonedScheduleWithFallback(
        id: 99001,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: _androidNotificationDetails(
          _dailyChannelId,
          'Daily Money Check-in',
          channelDescription: 'Friendly daily check-in reminder',
        ),
        preferredMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Optional notification permission; never block onboarding or settings.
    }
  }

  Future<void> _zonedScheduleWithFallback({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode preferredMode,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: preferredMode,
        matchDateTimeComponents: matchDateTimeComponents,
      );
    } catch (_) {
      if (preferredMode == AndroidScheduleMode.exactAllowWhileIdle) {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: matchDateTimeComponents,
        );
      }
    }
  }

  Future<void> cancelDailyCheckIn() async {
    if (kIsWeb) return;
    try {
      await init();
      if (!_initialized) return;
      await _plugin.cancel(id: 99001);
    } catch (_) {}
  }

  Future<bool> showTestNotification() async {
    if (kIsWeb) return false;
    try {
      final permitted = await _ensurePermission();
      if (!permitted) return false;
      await _plugin.show(
        id: 99002,
        title: 'Spendar notifications are working',
        body: 'Your daily check-ins and due reminders will appear here.',
        notificationDetails: _androidNotificationDetails(
          _testChannelId,
          'Test Notifications',
          channelDescription: 'Instant verification notifications',
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<NotificationStatus> getStatus() async {
    if (kIsWeb) {
      return const NotificationStatus(
        notificationsEnabled: false,
        exactAlarmsEnabled: false,
        pendingCount: 0,
      );
    }
    try {
      await init();
      if (!_initialized) {
        return const NotificationStatus(
          notificationsEnabled: false,
          exactAlarmsEnabled: false,
          pendingCount: 0,
        );
      }
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await androidPlugin?.areNotificationsEnabled() ?? true;
      final exact = await androidPlugin?.canScheduleExactNotifications() ?? false;
      final pending = await _plugin.pendingNotificationRequests();
      return NotificationStatus(
        notificationsEnabled: enabled,
        exactAlarmsEnabled: exact,
        pendingCount: pending.length,
      );
    } catch (_) {
      return const NotificationStatus(
        notificationsEnabled: false,
        exactAlarmsEnabled: false,
        pendingCount: 0,
      );
    }
  }
}
