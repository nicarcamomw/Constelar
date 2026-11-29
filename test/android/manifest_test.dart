import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the release app can reach the network (search, covers)', () {
    // Flutter only grants INTERNET to debug and profile builds: without it in
    // the main manifest, a release APK fails every request with "Failed host lookup".
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
  });
}
