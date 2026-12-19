import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The daily reminder. Android only: the web build has no reminder at all
/// rather than a half-working one.
class Reminders {
  // A new channel id, because Android fixes a channel's importance when it is
  // created: reusing the old one would keep the old, quieter behaviour.
  static const String channelId = 'daily_card_v2';
  static const String channelName = 'كارت النهاردة';
  static const int _id = 1001;

  static const String prefsHour = 'reminder_hour';
  static const String prefsMinute = 'reminder_minute';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Why the last call failed, if it did. The reminder row shows this instead
  /// of failing quietly: a notification that never arrives and says nothing is
  /// the worst version of this feature.
  static String? lastError;

  static bool get supported => !kIsWeb;

  static Future<bool> init() async {
    if (!supported) return false;
    if (_ready) return true;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Never stay on UTC: that fires the reminder hours off and looks exactly
      // like a reminder that never came.
      final offset = DateTime.now().timeZoneOffset;
      tz.setLocalLocation(tz.getLocation(_locationForOffset(offset)));
    }
    const InitializationSettings settings = InitializationSettings(
      // res/drawable/ic_notification.xml. The plugin looks the name up in
      // drawable only, and a name it cannot resolve makes initialize() fail,
      // which used to take the permission, the schedule and the test with it.
      android: AndroidInitializationSettings('ic_notification'),
    );
    try {
      await _plugin.initialize(settings: settings);
      _ready = true;
      lastError = null;
      return true;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  static String _locationForOffset(Duration offset) {
    final hours = offset.inMinutes ~/ 60;
    final sign = hours >= 0 ? '+' : '-';
    final h = hours.abs().toString().padLeft(2, '0');
    return 'Etc/GMT$sign$h';
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Asked at the moment the reader picks a time, never on launch.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    if (!await init()) return false;
    final android = _android;
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    // Exact alarms are what keep the reminder on the minute instead of inside
    // a doze window; if the system refuses we still schedule, inexactly.
    try {
      await android.requestExactAlarmsPermission();
    } catch (_) {}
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

  /// Exact when the OS allows it, inexact when it does not, and never silently
  /// nothing.
  static Future<AndroidScheduleMode> scheduleMode() async {
    final android = _android;
    if (android == null) return AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      final exact = await android.canScheduleExactNotifications();
      if (exact == true) return AndroidScheduleMode.exactAllowWhileIdle;
    } catch (_) {}
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static Future<bool> scheduleDaily({
    required int hour,
    required int minute,
    bool fromTomorrow = false,
  }) async {
    if (!supported) return false;
    if (!await init()) return false;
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

    try {
      await _plugin.zonedSchedule(
        id: _id,
        scheduledDate: first,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: 'تنبيه واحد في اليوم لسحب كارت النهاردة',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: await scheduleMode(),
        title: 'كارت النهاردة مستنيك',
        body: 'لسه مسحبتش كارت النهاردة. دقيقة واحدة وتشوفه.',
        matchDateTimeComponents: DateTimeComponents.time,
      );
      lastError = null;
      return true;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  /// Called the moment the card is turned: today's reminder is dropped and the
  /// next one moves to tomorrow, so nobody is reminded to do a thing they did.
  static Future<bool> skipToday({required int hour, required int minute}) =>
      scheduleDaily(hour: hour, minute: minute, fromTomorrow: true);

  /// Fires one notification straight away. This is the button that proves the
  /// channel is registered and the permission really granted, on a real phone,
  /// rather than trusting that the code compiles.
  static Future<bool> showTest() async {
    if (!supported) return false;
    if (!await init()) return false;
    try {
      await _plugin.show(
        id: 1002,
        title: 'التنبيه شغال',
        body: 'ده شكل التنبيه اللي هييجي كل يوم في الوقت اللي اخترته.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: 'تنبيه واحد في اليوم لسحب كارت النهاردة',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
      lastError = null;
      return true;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  /// What the operating system actually holds, not what the app meant to do.
  static Future<bool> hasScheduled() async {
    if (!supported) return false;
    if (!await init()) return false;
    try {
      final pending = await _plugin.pendingNotificationRequests();
      return pending.any((p) => p.id == _id);
    } catch (_) {
      return false;
    }
  }

  /// The time the app is aiming at, in the reader's own clock.
  static String nextFireLabel(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    final next = nextOccurrence(now, hour, minute);
    final suffix = next.hour < 12 ? 'ص' : 'م';
    final hour12 = next.hour % 12 == 0 ? 12 : next.hour % 12;
    final mm = next.minute.toString().padLeft(2, '0');
    const western = '0123456789';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    final clock = '$hour12:$mm $suffix'.split('').map((c) {
      final i = western.indexOf(c);
      return i == -1 ? c : arabic[i];
    }).join();
    return clock;
  }

  static String timezoneName() {
    try {
      return tz.local.name;
    } catch (_) {
      return '?';
    }
  }

  static Future<void> cancel() async {
    if (!supported) return;
    await init();
    await _plugin.cancel(id: _id);
  }
}import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The daily reminder. Android only: the web build has no reminder at all
/// rather than a half-working one.
class Reminders {
  // A new channel id, because Android fixes a channel's importance when it is
  // created: reusing the old one would keep the old, quieter behaviour.
  static const String channelId = 'daily_card_v2';
  static const String channelName = 'كارت النهاردة';
  static const int _id = 1001;

  static const String prefsHour = 'reminder_hour';
  static const String prefsMinute = 'reminder_minute';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Why the last call failed, if it did. The reminder row shows this instead
  /// of failing quietly: a notification that never arrives and says nothing is
  /// the worst version of this feature.
  static String? lastError;

  static bool get supported => !kIsWeb;

  static Future<bool> init() async {
    if (!supported) return false;
    if (_ready) return true;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Never stay on UTC: that fires the reminder hours off and looks exactly
      // like a reminder that never came.
      final offset = DateTime.now().timeZoneOffset;
      tz.setLocalLocation(tz.getLocation(_locationForOffset(offset)));
    }
    const InitializationSettings settings = InitializationSettings(
      // res/drawable/ic_notification.xml. The plugin looks the name up in
      // drawable only, and a name it cannot resolve makes initialize() fail,
      // which used to take the permission, the schedule and the test with it.
      android: AndroidInitializationSettings('ic_notification'),
    );
    try {
      await _plugin.initialize(settings: settings);
      _ready = true;
      lastError = null;
      return true;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  static String _locationForOffset(Duration offset) {
    final hours = offset.inMinutes ~/ 60;
    final sign = hours >= 0 ? '+' : '-';
    final h = hours.abs().toString().padLeft(2, '0');
    return 'Etc/GMT$sign$h';
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Asked at the moment the reader picks a time, never on launch.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    if (!await init()) return false;
    final android = _android;
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    // Exact alarms are what keep the reminder on the minute instead of inside
    // a doze window; if the system refuses we still schedule, inexactly.
    try {
      await android.requestExactAlarmsPermission();
    } catch (_) {}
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

  /// Exact when the OS allows it, inexact when it does not, and never silently
  /// nothing.
  static Future<AndroidScheduleMode> scheduleMode() async {
    final android = _android;
    if (android == null) return AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      final exact = await android.canScheduleExactNotifications();
      if (exact == true) return AndroidScheduleMode.exactAllowWhileIdle;
    } catch (_) {}
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static Future<bool> scheduleDaily({
    required int hour,
    required int minute,
    bool fromTomorrow = false,
  }) async {
    if (!supported) return false;
    if (!await init()) return false;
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

    try {
      await _plugin.zonedSchedule(
        id: _id,
        scheduledDate: first,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: 'تنبيه واحد في اليوم لسحب كارت النهاردة',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: await scheduleMode(),
        title: 'كارت النهاردة مستنيك',
        body: 'لسه مسحبتش كارت النهاردة. دقيقة واحدة وتشوفه.',
        matchDateTimeComponents: DateTimeComponents.time,
      );
      lastError = null;
      return true;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  /// Called the moment the card is turned: today's reminder is dropped and the
  /// next one moves to tomorrow, so nobody is reminded to do a thing they did.
  static Future<bool> skipToday({required int hour, required int minute}) =>
      scheduleDaily(hour: hour, minute: minute, fromTomorrow: true);

  /// Fires one notification straight away. This is the button that proves the
  /// channel is registered and the permission really granted, on a real phone,
  /// rather than trusting that the code compiles.
  static Future<bool> showTest() async {
    if (!supported) return false;
    if (!await init()) return false;
    try {
      await _plugin.show(
        id: 1002,
        title: 'التنبيه شغال',
        body: 'ده شكل التنبيه اللي هييجي كل يوم في الوقت اللي اخترته.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: 'تنبيه واحد في اليوم لسحب كارت النهاردة',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
      lastError = null;
      return true;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  /// What the operating system actually holds, not what the app meant to do.
  static Future<bool> hasScheduled() async {
    if (!supported) return false;
    if (!await init()) return false;
    try {
      final pending = await _plugin.pendingNotificationRequests();
      return pending.any((p) => p.id == _id);
    } catch (_) {
      return false;
    }
  }

  /// The time the app is aiming at, in the reader's own clock.
  static String nextFireLabel(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    final next = nextOccurrence(now, hour, minute);
    final suffix = next.hour < 12 ? 'ص' : 'م';
    final hour12 = next.hour % 12 == 0 ? 12 : next.hour % 12;
    final mm = next.minute.toString().padLeft(2, '0');
    const western = '0123456789';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    final clock = '$hour12:$mm $suffix'.split('').map((c) {
      final i = western.indexOf(c);
      return i == -1 ? c : arabic[i];
    }).join();
    return clock;
  }

  static String timezoneName() {
    try {
      return tz.local.name;
    } catch (_) {
      return '?';
    }
  }

  static Future<void> cancel() async {
    if (!supported) return;
    await init();
    await _plugin.cancel(id: _id);
  }
}
