import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class StreakReminderService {
  StreakReminderService._();
  static final instance = StreakReminderService._();

  static const _notificationId = 4101;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  Future<void> scheduleTomorrow() async {
    if (kIsWeb) return;
    await initialize();
    if (Platform.isIOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } else if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }

    await _plugin.cancel(_notificationId);
    final now = tz.TZDateTime.now(tz.local);
    final tomorrowAtEight = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + 1,
      20,
    );
    await _plugin.zonedSchedule(
      _notificationId,
      'Seriniz kaybolmasın 💞',
      'Sevgilini hiç özlemedin mi? Bugün together.’a uğra.',
      tomorrowAtEight,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_streak_reminders',
          'Günlük seri hatırlatmaları',
          channelDescription:
              'Birlikte olma serisini korumak için hatırlatmalar',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: 'daily-streak',
    );
  }
}
