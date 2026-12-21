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
  test('no exact-alarm permission is granted to the app', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    for (final perm in ['SCHEDULE_EXACT_ALARM', 'USE_EXACT_ALARM']) {
      final lines = manifest.split('\n').where((l) => l.contains(perm)).toList();
      for (final line in lines) {
        expect(line.contains('tools:node="remove"'), isTrue,
            reason: '$perm may only appear as a removal, not as a grant');
      }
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
