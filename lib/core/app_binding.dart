import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'fast_cores.dart';
import 'frame_log.dart';

/// The app's binding: Flutter's own, with what it asks of the phone passing
/// through [TextActionsMessenger] (and, in a measuring build, noted).
class AppBinding extends WidgetsFlutterBinding {
  static WidgetsBinding? _made;

  static WidgetsBinding ensureInitialized() => _made ??= AppBinding();

  @override
  BinaryMessenger createBinaryMessenger() =>
      TextActionsMessenger(FrameLog.noting(super.createBinaryMessenger()));

  @override
  void handleBeginFrame(Duration? rawTimeStamp) {
    if (FrameLog.enabled) CoreProbe.begin();
    super.handleBeginFrame(rawTimeStamp);
  }

  @override
  void handleDrawFrame() {
    super.handleDrawFrame();
    if (FrameLog.enabled) FrameLog.ran(CoreProbe.end());
  }
}

/// Answers which apps offer something for a text selected ("Traducir"…)
/// without holding the app's thread.
///
/// Every text box asks it as it's made, and Flutter's own answer looks up
/// every one of those apps and reads its name on the thread that draws: on a
/// phone with many, Buscar's boxes held the opening 300 ms. Here it's asked
/// once, on another thread (MainActivity), and every box gets that answer.
class TextActionsMessenger implements BinaryMessenger {
  TextActionsMessenger(this._phone);

  final BinaryMessenger _phone;

  /// Flutter's channel, and Constelar's, which answers the same.
  static const flutters = 'flutter/processtext', ours = 'constelar/texts';

  static const _codec = StandardMethodCodec();
  static final _query = _codec.encodeMethodCall(
    const MethodCall('ProcessText.queryTextActions'),
  );

  Future<ByteData?>? _apps;

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    if (channel != flutters ||
        message == null ||
        defaultTargetPlatform != TargetPlatform.android) {
      return _phone.send(channel, message);
    }
    return _codec.decodeMethodCall(message).method.endsWith('queryTextActions')
        ? _apps ??= _ask()
        : _act(message);
  }

  Future<ByteData?> _ask() async {
    final answer = await _phone.send(
      ours,
      _codec.encodeMethodCall(const MethodCall('query')),
    );
    // A first byte of 0 says it went well; otherwise, as Flutter does it.
    if (answer != null && answer.lengthInBytes > 0 && answer.getUint8(0) == 0) {
      return answer;
    }
    return _phone.send(flutters, _query);
  }

  /// One of them chosen: Flutter's side opens only what it has looked up
  /// itself, so it does so now.
  Future<ByteData?> _act(ByteData message) async {
    await _phone.send(flutters, _query);
    return _phone.send(flutters, message);
  }

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      _phone.setMessageHandler(channel, handler);

  @override
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    PlatformMessageResponseCallback? callback,
  ) =>
      // ignore: deprecated_member_use
      _phone.handlePlatformMessage(channel, data, callback);
}
