import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// A kind of notice, as Android lists them in the app's settings: each can be
/// silenced there on its own.
class NoticeChannel {
  const NoticeChannel({
    required this.id,
    required this.name,
    required this.description,
  });

  final String id;
  final String name;
  final String description;
}

/// A button on a notice: a tap opens the app and hands it [id].
class NoticeAction {
  const NoticeAction(this.id, this.title);

  final String id;
  final String title;
}

/// Whose a notice is: its small icon, and its color in the shade. In the
/// status bar Android keeps only the icon's shape, so each world has its own
/// (drawn by tool/notice_icons.py).
enum NoticeMark {
  /// The moon and two stars.
  tsuki('ic_stat_tsuki', Color(0xFF5BC2FF)),

  /// The sun and the stars that go round it, golden.
  sunny('ic_stat_sunny', Color(0xFFFFC454)),

  /// The two together: the whole app's. Its [picture] shows each in its own
  /// color, which no small icon can.
  both('ic_stat_constelar', Color(0xFF5BC2FF), picture: 'notice_constelar');

  const NoticeMark(this.icon, this.color, {this.picture});

  final String icon;
  final Color color;

  /// The drawable beside its words, for a notice with no picture of its own.
  final String? picture;
}

/// One notice, with its words, to show at [at] (local time).
class PhoneNotice {
  const PhoneNotice({
    required this.id,
    required this.channel,
    required this.at,
    required this.title,
    required this.body,
    required this.route,
    this.lasts,
    this.expanded = false,
    this.picture,
    this.mark = NoticeMark.both,
    this.color,
    this.actions = const [],
  });

  final int id;
  final NoticeChannel channel;
  final DateTime at;
  final String title;
  final String body;

  /// Where a tap on it leads.
  final String route;

  /// How long it stays in the shade if nobody touches it; null, for good.
  final Duration? lasts;

  /// Its body shown whole when it's opened up, not cut to one line.
  final bool expanded;

  /// A picture beside its words (PNG); none, its [mark]'s.
  final Uint8List? picture;

  /// The world it comes from.
  final NoticeMark mark;

  /// Its accent; none, its [mark]'s.
  final Color? color;

  /// Its buttons, at most three.
  final List<NoticeAction> actions;
}

/// The phone's notification shade.
abstract interface class NotificationService {
  /// Whether notices can show; with [ask], asks the Controller first if
  /// Android lets the app ask.
  Future<bool> permitted({bool ask = false});

  /// Puts these notices in place of every one waiting to show. Those
  /// already in the shade stay (a launch told this morning isn't taken back
  /// because the library changed), except the ones in [withdraw]: no
  /// longer true.
  Future<void> replaceAll(
    List<PhoneNotice> notices, {
    Set<int> withdraw = const {},
  });

  /// Takes away every notice, waiting or shown, but the ones in [except].
  Future<void> cancelAll({Set<int> except = const {}});

  /// Shows [notice] now, leaving every other one (waiting or shown) as it is.
  Future<void> showNow(PhoneNotice notice);

  /// Shows [notice] for good (it can't be swiped away), its clock counting
  /// from [since] on its own: what's going on right now.
  Future<void> showOngoing(PhoneNotice notice, {required DateTime since});

  /// Takes the notice [id] away, waiting or shown.
  Future<void> cancel(int id);
}

/// Where the phone has no notices (the web preview, tests).
class NoNotifications implements NotificationService {
  const NoNotifications();

  @override
  Future<bool> permitted({bool ask = false}) async => false;

  @override
  Future<void> replaceAll(
    List<PhoneNotice> notices, {
    Set<int> withdraw = const {},
  }) async {}

  @override
  Future<void> cancelAll({Set<int> except = const {}}) async {}

  @override
  Future<void> showNow(PhoneNotice notice) async {}

  @override
  Future<void> showOngoing(
    PhoneNotice notice, {
    required DateTime since,
  }) async {}

  @override
  Future<void> cancel(int id) async {}
}

/// Android's notices, scheduled ahead (flutter_local_notifications). They
/// show with the app closed and survive a restart.
class LocalNotifications implements NotificationService {
  LocalNotifications._();

  static LocalNotifications? instance;

  final _plugin = FlutterLocalNotificationsPlugin();

  /// Sets the plugin up at launch. [onOpen] gets the route of a notice
  /// tapped (also the one that opened the app). Null where it can't run.
  /// [onAction] gets the id of a notice's button tapped, instead.
  static Future<LocalNotifications?> start({
    required void Function(String route) onOpen,
    void Function(String action)? onAction,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final n = LocalNotifications._();
      await n._plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_constelar'),
        ),
        onDidReceiveNotificationResponse: (r) => _respond(r, onOpen, onAction),
      );
      final launch = await n._plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        if (launch!.notificationResponse case final r?) {
          _respond(r, onOpen, onAction);
        }
      }
      return instance = n;
    } on Object {
      return null;
    }
  }

  static void _respond(
    NotificationResponse r,
    void Function(String route) onOpen,
    void Function(String action)? onAction,
  ) {
    if (r.actionId case final action? when action.isNotEmpty) {
      onAction?.call(action);
    }
    if (r.payload case final route? when route.isNotEmpty) onOpen(route);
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
    Set<int> withdraw = const {},
  }) async {
    try {
      // Only what's waiting and no longer true: cancelling all would also
      // clear the shade, and one planned again takes its own place.
      final waiting = await _plugin.pendingNotificationRequests();
      final again = {for (final n in notices) n.id};
      for (final id in {
        ...waiting.map((r) => r.id).where((id) => !again.contains(id)),
        ...withdraw,
      }) {
        await _plugin.cancel(id: id);
        await _breath();
      }
    } on Object {
      await _plugin.cancelAll();
    }
    for (final n in notices) {
      try {
        await _plugin.zonedSchedule(
          id: n.id,
          // The local hour, as an instant: no time zone database needed.
          scheduledDate: tz.TZDateTime.from(n.at, tz.UTC),
          notificationDetails: _details(n),
          // Inexact: no special alarm permission; a few minutes late at most.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: n.title,
          body: n.body,
          payload: n.route,
        );
      } on Object {
        // One that can't be scheduled doesn't stop the rest; nor does it
        // stay as it was before.
        await _plugin.cancel(id: n.id).catchError((Object _) {});
      }
      await _breath();
    }
  }

  /// Between one and the next: the phone writes its whole list each time,
  /// on the thread that draws the app.
  static Future<void> _breath() =>
      Future<void>.delayed(const Duration(milliseconds: 24));

  /// How [n] shows on Android: its channel, color, picture and buttons.
  static NotificationDetails _details(PhoneNotice n) => NotificationDetails(
    android: AndroidNotificationDetails(
      n.channel.id,
      n.channel.name,
      channelDescription: n.channel.description,
      icon: n.mark.icon,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      color: n.color ?? n.mark.color,
      timeoutAfter: n.lasts?.inMilliseconds,
      largeIcon: switch (n.picture) {
        final png? => ByteArrayAndroidBitmap(png),
        null => switch (n.mark.picture) {
          final name? => DrawableResourceAndroidBitmap(name),
          null => null,
        },
      },
      styleInformation: n.expanded ? BigTextStyleInformation(n.body) : null,
      actions: [
        for (final a in n.actions)
          AndroidNotificationAction(
            a.id,
            a.title,
            // In the app, where the library is: it opens.
            showsUserInterface: true,
          ),
      ],
    ),
  );

  @override
  Future<void> showNow(PhoneNotice notice) async {
    try {
      await _plugin.show(
        id: notice.id,
        title: notice.title,
        body: notice.body,
        notificationDetails: _details(notice),
        payload: notice.route,
      );
    } on Object {
      // A notice that can't show isn't worth a failure.
    }
  }

  @override
  Future<void> showOngoing(PhoneNotice n, {required DateTime since}) async {
    try {
      await _plugin.show(
        id: n.id,
        title: n.title,
        body: n.body,
        payload: n.route,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            n.channel.id,
            n.channel.name,
            channelDescription: n.channel.description,
            icon: n.mark.icon,
            // Quiet: it's there to be glanced at, never to call.
            importance: Importance.low,
            priority: Priority.low,
            color: n.color ?? n.mark.color,
            ongoing: true,
            // Android 16 keeps it in sight as a Live Update: a chip in the
            // status bar and a place of its own on the lock screen. With no
            // short text given, the chip counts the time itself.
            requestPromotedOngoing: true,
            autoCancel: false,
            onlyAlertOnce: true,
            showWhen: true,
            when: since.millisecondsSinceEpoch,
            usesChronometer: true,
            category: AndroidNotificationCategory.stopwatch,
            actions: [
              for (final a in n.actions)
                AndroidNotificationAction(
                  a.id,
                  a.title,
                  showsUserInterface: true,
                  cancelNotification: false,
                ),
            ],
          ),
        ),
      );
    } on Object {
      // A notice that can't show isn't worth a failure.
    }
  }

  @override
  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } on Object {
      // Already gone.
    }
  }

  @override
  Future<void> cancelAll({Set<int> except = const {}}) async {
    try {
      if (except.isEmpty) return await _plugin.cancelAll();
      await _plugin.cancelAllPendingNotifications();
      for (final n in await _plugin.getActiveNotifications()) {
        if (n.id case final id? when !except.contains(id)) {
          await _plugin.cancel(id: id, tag: n.tag);
        }
      }
    } on Object {
      // Nothing waiting, or the plugin is gone.
    }
  }
}
