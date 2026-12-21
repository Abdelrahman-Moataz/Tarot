import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The release build has no network without this permission, and the reader
/// is a network call. Flutter only puts INTERNET in the debug and profile
/// manifests, so it has to be declared for release explicitly - it was not,
/// and 0.1.4 shipped with a reader that could never reach its function.
void main() {
  test('the main manifest declares the INTERNET permission', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest.contains('android.permission.INTERNET'), isTrue,
        reason: 'release builds need INTERNET in android/app/src/main/AndroidManifest.xml');
  });

  // He opened Settings > Apps > تاروت > Alarms and reminders and the toggle
  // would not move: the app asked for exact alarms, which Android will not
  // grant for this, and the reminder never needed them. These two hold the
  // app to asking for the notification permission and nothing else.
  test('the manifest grants no exact-alarm permission', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    for (final perm in ['SCHEDULE_EXACT_ALARM', 'USE_EXACT_ALARM']) {
      expect(manifest.contains('android:name="android.permission.$perm"'), isFalse,
          reason: '$perm must never be requested: the reminder is inexact and '
              'the special-access page is a dead end for this app');
    }
  });

  test('the app never asks for exact-alarm access', () {
    final src = File('lib/notifications.dart').readAsStringSync();
    expect(src.contains('requestExactAlarmsPermission'), isFalse);
    expect(src.contains('canScheduleExactNotifications'), isFalse);
    expect(src.contains('AndroidScheduleMode.exactAllowWhileIdle'), isFalse,
        reason: 'the reminder is scheduled inexactly, on purpose');
  });
}
