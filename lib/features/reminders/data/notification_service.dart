import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Service for local notifications (teacher reminders).
class NotificationService {
  NotificationService() {
    _init();
  }

  static final _notifications = FlutterLocalNotificationsPlugin();

  static const _dailySummaryId = 0;
  static const _monthStartId = 1;
  static const _dueTomorrowId = 2;

  Future<void> _init() async {
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(settings);
  }

  /// Schedule daily summary at a chosen time.
  Future<void> scheduleDailySummary({
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await _notifications.cancel(_dailySummaryId);

    await _notifications.zonedSchedule(
      _dailySummaryId,
      title,
      body,
      _nextInstanceOf(hour, minute),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_summary',
          'Daily Summary',
          channelDescription: 'Daily fee collection summary',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: const DateTimeComponents.time(),
    );
  }

  /// Schedule month-start reminder to review invoices.
  Future<void> scheduleMonthStart({
    required int day,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await _notifications.cancel(_monthStartId);

    await _notifications.zonedSchedule(
      _monthStartId,
      title,
      body,
      _nextInstanceOfDay(day, hour, minute),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'month_start',
          'Month Start',
          channelDescription: 'Monthly invoice review reminder',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime(),
    );
  }

  /// Show "5 payments due tomorrow" notification.
  Future<void> showDueTomorrow(int count) async {
    await _notifications.cancel(_dueTomorrowId);

    await _notifications.show(
      _dueTomorrowId,
      '$count payments due tomorrow',
      'Review and send reminders to guardians',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'due_tomorrow',
          'Due Tomorrow',
          channelDescription: 'Payments due tomorrow',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// Cancel all scheduled notifications.
  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }

  /// Cancel a specific notification.
  Future<void> cancel(int id) async {
    await _notifications.cancel(id);
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOfDay(int day, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = tz.TZDateTime(tz.local, now.year, now.month + 1, day, hour, minute);
    }
    return scheduled;
  }
}
