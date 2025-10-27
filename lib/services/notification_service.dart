import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:proto_app/schedule_model.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    
    try {
      tz.initializeTimeZones();
      // Use local timezone from device
      final String currentTimeZone = DateTime.now().timeZoneName;
      // For now, use UTC if device timezone not available
      try {
        tz.setLocalLocation(tz.getLocation(currentTimeZone));
      } catch (e) {
        // Fallback to UTC
        tz.setLocalLocation(tz.getLocation('UTC'));
      }

      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {
          // Handle notification tap
        },
      );

      // Request permissions for Android 13+
      await _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      
      _initialized = true;
    } catch (e) {
      print('Failed to initialize notifications: $e');
    }
  }

  static Future<void> scheduleNotification(Schedule schedule) async {
    if (schedule.id == null) {
      print('⚠️ Cannot schedule notification: schedule ID is null');
      return;
    }

    print('📅 Scheduling notifications for ${schedule.petName} at ${schedule.dateTime}');
    print('   Notification ID base: ${schedule.id}');

    const androidDetails = AndroidNotificationDetails(
      'feeding_schedule',
      'Feeding Reminders',
      channelDescription: 'Notifications for pet feeding schedules',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule 10 minutes before
    final time10min = schedule.dateTime.subtract(const Duration(minutes: 10));
    if (time10min.isAfter(DateTime.now())) {
      print('   ✅ Scheduling 10-min notification at $time10min');
      await _notifications.zonedSchedule(
        schedule.id! * 100 + 10, // Unique ID
        '🐾 Feeding Time Alert!',
        'Time to feed ${schedule.petName} - ${schedule.option} in 10 minutes!',
        tz.TZDateTime.from(time10min, tz.local),
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } else {
      print('   ⏭️ Skipping 10-min notification (time has passed)');
    }

    // Schedule 5 minutes before
    final time5min = schedule.dateTime.subtract(const Duration(minutes: 5));
    if (time5min.isAfter(DateTime.now())) {
      print('   ✅ Scheduling 5-min notification at $time5min');
      await _notifications.zonedSchedule(
        schedule.id! * 100 + 5, // Unique ID
        '🐾 Feeding Time Alert!',
        'Time to feed ${schedule.petName} - ${schedule.option} in 5 minutes!',
        tz.TZDateTime.from(time5min, tz.local),
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } else {
      print('   ⏭️ Skipping 5-min notification (time has passed)');
    }

    // Schedule 1 minute before
    final time1min = schedule.dateTime.subtract(const Duration(minutes: 1));
    if (time1min.isAfter(DateTime.now())) {
      print('   ✅ Scheduling 1-min notification at $time1min');
      await _notifications.zonedSchedule(
        schedule.id! * 100 + 1, // Unique ID
        '🐾 Feeding Time Alert!',
        'Time to feed ${schedule.petName} - ${schedule.option} in 1 minute!',
        tz.TZDateTime.from(time1min, tz.local),
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } else {
      print('   ⏭️ Skipping 1-min notification (time has passed)');
    }
    
    print('✅ Notification scheduling complete for ${schedule.petName}');
  }

  static Future<void> cancelNotification(int id) async {
    print('🗑️ Cancelling notifications for schedule ID: $id');
    // Cancel all 3 notifications for this schedule
    await _notifications.cancel(id * 100 + 10); // 10 min notification
    await _notifications.cancel(id * 100 + 5);  // 5 min notification
    await _notifications.cancel(id * 100 + 1);  // 1 min notification
    print('✅ Cancelled notifications: ${id * 100 + 10}, ${id * 100 + 5}, ${id * 100 + 1}');
  }

  static Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  // Show immediate notification (for testing)
  static Future<void> showImmediateNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'feeding_schedule',
      'Feeding Reminders',
      channelDescription: 'Notifications for pet feeding schedules',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      0,
      title,
      body,
      notificationDetails,
    );
  }
}
