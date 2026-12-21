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
      // like a reminder that never came. A fixed offset cannot fail.
      tz.setLocalLocation(locationForOffset(DateTime.now().timeZoneOffset));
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

  /// A fixed offset, built instead of looked up by name.
  ///
  /// The old fallback asked the database for a name it assembled as
  /// "Etc/GMT+02": the database spells those "Etc/GMT+2", so the lookup threw,
  /// and the throw escaped into the daily screen's reminder row. Even when a
  /// name like that resolves, the Etc ones carry the opposite sign, so the
  /// reminder would have fired hours off. Building the zone cannot fail.
  @visibleForTesting
  static tz.Location locationForOffset(Duration offset) => tz.Location(
        'local-offset',
        [0],
        [0],
        [tz.TimeZone(offset, isDst: false, abbreviation: 'LOCAL')],
      );

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Asked at the moment the reader picks a time, never on launch.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    if (!await init()) return false;
    final android = _android;
    if (android == null) return false;
    // The notification permission is the only thing this app ever asks for.
    // It used to also ask for exact alarms, which took him to a system page
    // whose toggle will not move for an app that has no business needing it:
    // a dead end, and a permission the reminder never needed.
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

  /// Always inexact, on purpose.
  ///
  /// A daily card reminder does not need to fire to the second: a few minutes
  /// late is fine, and it lets the app work with the ordinary notification
  /// permission alone. Exact alarms need a special access that Android will
  /// not hand out for this, and asking for it led him to a settings page whose
  /// toggle cannot be turned on.
  ///
  /// inexactAllowWhileIdle is AlarmManager.setAndAllowWhileIdle: it survives
  /// doze, needs no special access, and fires inside a window the system
  /// chooses rather than never.
  static AndroidScheduleMode get scheduleMode => AndroidScheduleMode.inexactAllowWhileIdle;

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
        androidScheduleMode: scheduleMode,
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
