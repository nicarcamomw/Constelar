import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// One notice, with its words, to show at [at] (local time).
class PhoneNotice {
  const PhoneNotice({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.route,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;

  /// Where a tap on it leads.
  final String route;
}

/// The phone's notification shade.
abstract interface class NotificationService {
  /// Whether notices can show; with [ask], asks the Controller first if
  /// Android lets the app ask.
  Future<bool> permitted({bool ask = false});

  /// Puts these notices in place of every one waiting.
  Future<void> replaceAll(
    List<PhoneNotice> notices, {
    required String channelName,
    required String channelDescription,
  });

  Future<void> cancelAll();
}

/// Where the phone has no notices (the web preview, tests).
class NoNotifications implements NotificationService {
  const NoNotifications();

  @override
  Future<bool> permitted({bool ask = false}) async => false;

  @override
  Future<void> replaceAll(
    List<PhoneNotice> notices, {
    required String channelName,
    required String channelDescription,
  }) async {}

  @override
  Future<void> cancelAll() async {}
}

/// Android's notices, scheduled ahead (flutter_local_notifications). They
/// show with the app closed and survive a restart.
class LocalNotifications implements NotificationService {
  LocalNotifications._();

  static LocalNotifications? instance;

  final _plugin = FlutterLocalNotificationsPlugin();

  static const _channelId = 'estrenos';

  /// Sets the plugin up at launch. [onOpen] gets the route of a notice
  /// tapped (also the one that opened the app). Null where it can't run.
  static Future<LocalNotifications?> start({
    required void Function(String route) onOpen,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final n = LocalNotifications._();
      await n._plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_constelar'),
        ),
        onDidReceiveNotificationResponse: (r) {
          if (r.payload case final route? when route.isNotEmpty) onOpen(route);
        },
      );
      final launch = await n._plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        final route = launch!.notificationResponse?.payload;
        if (route != null && route.isNotEmpty) onOpen(route);
      }
      return instance = n;
    } on Object {
      return null;
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> permitted({bool ask = false}) async {
    try {
      final android = _android;
      if (android == null) return false;
      if (await android.areNotificationsEnabled() ?? false) return true;
      if (!ask) return false;
      return await android.requestNotificationsPermission() ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> replaceAll(
    List<PhoneNotice> notices, {
    required String channelName,
    required String channelDescription,
  }) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        channelName,
        channelDescription: channelDescription,
        icon: 'ic_stat_constelar',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        color: const Color(0xFF7FB8FF),
      ),
    );
    await _plugin.cancelAll();
    for (final n in notices) {
      try {
        await _plugin.zonedSchedule(
          id: n.id,
          // The local hour, as an instant: no time zone database needed.
          scheduledDate: tz.TZDateTime.from(n.at, tz.UTC),
          notificationDetails: details,
          // Inexact: no special alarm permission; a few minutes late at most.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: n.title,
          body: n.body,
          payload: n.route,
        );
      } on Object {
        // One that can't be scheduled doesn't stop the rest.
      }
    }
  }

  @override
  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } on Object {
      // Nothing waiting, or the plugin is gone.
    }
  }
}
