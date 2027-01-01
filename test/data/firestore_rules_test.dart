import 'dart:io';

import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/data/cloud/racha_relay.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('las reglas de la nube dejan entrar todo lo que la app guarda', () {
    final rules = File('firestore.rules').readAsStringSync();
    final list = RegExp(r'collection in \[([^\]]+)\]').firstMatch(rules)![1]!;
    final open = {for (final m in RegExp("'([^']+)'").allMatches(list)) m[1]!};
    // One missing there would stop the whole sync.
    expect(open, {...CloudSync.collections, devicesCollection});
  });
}
