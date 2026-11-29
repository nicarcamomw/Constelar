import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Every test speaks Spanish, the app's first language, with its number
/// and date formats loaded.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Intl.defaultLocale = 'es';
  await initializeDateFormatting();
  await testMain();
}
