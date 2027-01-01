import 'dart:convert';

import 'package:constelar/core/theme/constelar_icons.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/navigation/app_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Inicio lleva la marca de cada mundo, y su letra viaja con la app',
    () async {
      expect(AppShell.icons(Ambiente.tsuki).first, ConstelarIcons.moon);
      expect(AppShell.icons(Ambiente.sunny).first, ConstelarIcons.sun);

      final fonts = jsonDecode(
        await rootBundle.loadString('FontManifest.json'),
      );
      final ours = (fonts as List).singleWhere(
        (f) => (f as Map)['family'] == ConstelarIcons.moon.fontFamily,
      );
      final asset = ((ours as Map)['fonts'] as List).first as Map;
      final font = await rootBundle.load(asset['asset'] as String);
      expect(font.lengthInBytes, greaterThan(500));
    },
  );
}
