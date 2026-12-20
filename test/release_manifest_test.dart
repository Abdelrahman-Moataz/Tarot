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
}
