import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The daily reminder. Android only: the web build has no reminder at all
/// rather than a half-working one.
class Reminders {
  static const String channelId = 'daily_card';
  static const String channelName = 'كارت النهارده';
  static const int _id = 1001;

  static const String prefsHour = 'reminder_hour';
  static const String prefsMinute = 'reminder_minute';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static bool get supported => !kIsWeb;

  static Future<bool> init() async {
    if (!supported) return false;
    if (_ready) return true;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Keep the default location rather than block the reminder.
    }
    const InitializationSettings settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: settings);
    _ready = true;
    return true;
  }

  /// Asked at the moment the reader picks a time, never on launch.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    await init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  /// The first time the reminder should fire. Pure so it can be tested
  /// without a device: today at the chosen time when that is still ahead,
  /// otherwise tomorrow, and always tomorrow once today's card is drawn.
  static DateTime nextOccurrence(
    DateTime now,
    int hour,
    int minute, {
    bool fromTomorrow = false,
  }) {
    final today = DateTime(now.year, now.month, now.day, hour, minute);
    if (fromTomorrow || !today.isAfter(now)) {
      return today.add(const Duration(days: 1));
    }
    return today;
  }

  static Future<void> scheduleDaily({
    required int hour,
    required int minute,
    bool fromTomorrow = false,
  }) async {
    if (!supported) return;
    await init();
    await _plugin.cancel(id: _id);

    final now = tz.TZDateTime.now(tz.local);
    final next = nextOccurrence(now, hour, minute, fromTomorrow: fromTomorrow);
    final first = tz.TZDateTime(
      tz.local,
      next.year,
      next.month,
      next.day,
      next.hour,
      next.minute,
    );

    await _plugin.zonedSchedule(
      id: _id,
      scheduledDate: first,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: 'تنبيه واحد في اليوم لسحب كارت النهارده',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: 'كارت النهارده مستنيك',
      body: 'لسه مسحبتش كارت النهارده. دقيقة واحدة وتشوفه.',
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Called the moment the card is turned: today's reminder is dropped and the
  /// next one moves to tomorrow, so nobody is reminded to do a thing they did.
  static Future<void> skipToday({required int hour, required int minute}) async {
    await scheduleDaily(hour: hour, minute: minute, fromTomorrow: true);
  }

  /// Fires one notification straight away. This is the button that proves the
  /// channel is registered and the permission really granted, on a real phone,
  /// rather than trusting that the code compiles.
  static Future<void> showTest() async {
    if (!supported) return;
    await init();
    await _plugin.show(
      id: 1002,
      title: 'التنبيه شغال',
      body: 'ده شكل التنبيه اللي هييجي كل يوم في الوقت اللي اخترته.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: 'تنبيه واحد في اليوم لسحب كارت النهارده',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  static Future<void> cancel() async {
    if (!supported) return;
    await init();
    await _plugin.cancel(id: _id);
  }
}
