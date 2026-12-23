import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('the release app can reach the network (search, covers)', () {
    // Flutter only grants INTERNET to debug and profile builds: without it in
    // the main manifest, a release APK fails every request with "Failed host lookup".
    expect(manifest, contains('android.permission.INTERNET'));
  });

  test('the world lit can be a Live Update, and back shows where it goes', () {
    // Android ignores both, silently, without these.
    expect(
      manifest,
      contains('android.permission.POST_PROMOTED_NOTIFICATIONS'),
    );
    expect(manifest, contains('android:enableOnBackInvokedCallback="true"'));
    expect(
      File('lib/data/notifications/notification_service.dart')
          .readAsStringSync(),
      contains('requestPromotedOngoing: true'),
    );
  });
}
