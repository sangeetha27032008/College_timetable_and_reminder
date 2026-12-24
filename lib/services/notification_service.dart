import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static const String channelId = 'campus_class_channel';

  // Generate a consistent notification ID from the Firestore document ID.
  static int stableNotificationId(String docId) {
    int hash = 0;

    for (final code in docId.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }

    return hash;
  }

  // Initialize notifications.
  static Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    try {
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(
        tz.getLocation(timezoneInfo.identifier),
      );
    } catch (e) {
      tz.setLocalLocation(
        tz.getLocation('Asia/Kolkata'),
      );
    }

    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const settings = InitializationSettings(
      android: androidSettings,
    );

    await _plugin.initialize(settings: settings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        'Class Notifications',
        description: 'Notifications before scheduled classes',
        importance: Importance.max,
      ),
    );

    _initialized = true;
  }

  // Notification display settings.
  static NotificationDetails get _notificationDetails {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        'Class Notifications',
        channelDescription: 'Notifications before scheduled classes',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      ),
    );
  }

  // Schedule a notification 5 minutes before class.
  static Future<void> scheduleClassNotification({
    required int id,
    required String subject,
    required String day,
    required String startTime,
  }) async {
    await initialize();

    final weekday = _getWeekday(day);
    final time = _parseTime(startTime);

    if (weekday == null || time == null) {
      await _plugin.cancel(id: id);
      return;
    }

    final now = tz.TZDateTime.now(tz.local);

    var classDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    // Find the next occurrence of this class.
    while (classDate.weekday != weekday ||
        !classDate.isAfter(now)) {
      classDate = classDate.add(
        const Duration(days: 1),
      );
    }

    // Notification time is 5 minutes before class.
    final notificationDate = classDate.subtract(
      const Duration(minutes: 5),
    );

    // Remove any previously scheduled notification with this ID.
    await _plugin.cancel(id: id);

    // Do not schedule if the notification time has already passed.
    if (!notificationDate.isAfter(now)) {
      return;
    }

    await _plugin.zonedSchedule(
      id: id,
      title: 'Upcoming Class',
      body: '$subject starts in 5 minutes',
      scheduledDate: notificationDate,
      notificationDetails: _notificationDetails,
      androidScheduleMode:
      AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents:
      DateTimeComponents.dayOfWeekAndTime,
    );
  }

  // Compatibility method for existing reminder calls.
  static Future<void> scheduleReminder({
    required int id,
    required String subject,
    required String day,
    required String startTime,
  }) async {
    await scheduleClassNotification(
      id: id,
      subject: subject,
      day: day,
      startTime: startTime,
    );
  }

  // Cancel one notification.
  static Future<void> cancelReminder(int id) async {
    await initialize();
    await _plugin.cancel(id: id);
  }

  // Cancel all notifications.
  static Future<void> cancelAllReminders() async {
    await initialize();
    await _plugin.cancelAll();
  }

  // Convert weekday name into weekday number.
  static int? _getWeekday(String day) {
    switch (day.trim().toLowerCase()) {
      case 'monday':
        return DateTime.monday;
      case 'tuesday':
        return DateTime.tuesday;
      case 'wednesday':
        return DateTime.wednesday;
      case 'thursday':
        return DateTime.thursday;
      case 'friday':
        return DateTime.friday;
      case 'saturday':
        return DateTime.saturday;
      case 'sunday':
        return DateTime.sunday;
      default:
        return null;
    }
  }

  // Parse time such as 09:00 AM or 14:30.
  static ({int hour, int minute})? _parseTime(String value) {
    try {
      final input = value.trim().toUpperCase();

      final isPM = input.contains('PM');
      final isAM = input.contains('AM');

      final cleanValue = input
          .replaceAll('AM', '')
          .replaceAll('PM', '')
          .trim();

      final parts = cleanValue.split(':');

      if (parts.length != 2) return null;

      int hour = int.parse(parts[0].trim());
      final minute = int.parse(parts[1].trim());

      if (minute < 0 || minute > 59) return null;

      if (isPM && hour != 12) {
        hour += 12;
      } else if (isAM && hour == 12) {
        hour = 0;
      }

      if (hour < 0 || hour > 23) return null;

      return (
      hour: hour,
      minute: minute,
      );
    } catch (e) {
      return null;
    }
  }
}