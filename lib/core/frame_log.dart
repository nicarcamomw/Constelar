import 'dart:async';
import 'dart:developer' show Timeline;
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

/// Every frame the phone draws, written down: how long it took to build
/// (Dart) and to draw (the GPU), and what was going on (the page, the
/// world, a scroll). Only in a measuring build (`--dart-define=MEDIR=true`):
/// anywhere else it's never started and each [mark] is a no-op the compiler
/// leaves out.
///
/// It goes to a file a few lines at a time, so a launch measured is kept
/// even if the app is closed to measure the next one; Perfil shares it.
///
/// The file, one line each, tab-separated:
///   `# …`                 a session starting, and the phone it runs on
///   `f t build raster total`  a frame: when its vsync came (ms since the
///                         session began), its build and raster, and its
///                         whole span from vsync to the last pixel (ms)
///   `m t what`            something that happened then
///   `p t core MHz ran`    a frame built, by the marks' clock: on which of the
///                         phone's cores, how fast it was going, and for how
///                         long the app's thread really ran (ms)
///   `c now done`          the marks' clock as the first frames came, and
///                         the last of them finishing, by the frames' clock
abstract final class FrameLog {
  /// Whether this build measures.
  static const enabled = bool.fromEnvironment('MEDIR');

  static final _pending = StringBuffer();
  static int _origin = 0;
  static int _frames = 0;
  static Timer? _flush;
  static File? _file;
  static String _header = '';
  static Future<void> _writing = Future.value();

  /// The file grows by about 30 bytes a frame: past this it starts again.
  static const _maxBytes = 12 * 1024 * 1024;

  /// Frames written this session, for Perfil to show.
  static final frames = ValueNotifier<int>(0);

  /// [phone], and in a measuring build what's asked of it as the app opens
  /// noted, with how long it took to answer.
  static BinaryMessenger noting(BinaryMessenger phone) =>
      enabled ? _MeasuredMessenger(phone) : phone;

  /// How long after the start what's asked of the phone, and what holds the
  /// app's thread, is noted.
  static const _opening = 8000;

  static bool get _opens =>
      _origin != 0 && _ms(Timeline.now - _origin) < _opening;

  /// Notes each time the app's thread was held for a while, whoever did it:
  /// a frame's own work is known; this is all the rest.
  static void _listenHeld() {
    const step = Duration(milliseconds: 4);
    var last = Timeline.now;
    Timer.periodic(step, (t) {
      final now = Timeline.now;
      final held = _ms(now - last);
      last = now;
      if (held > 24) mark('hilo ocupado ${held.round()} ms');
      if (!_opens) t.cancel();
    });
  }

  /// Begins the session, as early as `main` can. Nothing waits for its file:
  /// it's the app's own opening that's measured.
  static void start() {
    if (!enabled) return;
    _origin = Timeline.now;
    final view = ui.PlatformDispatcher.instance.implicitView;
    final size = view?.physicalSize;
    _pending.writeln(
      _header =
          '# sesión ${DateTime.now().toIso8601String()} · '
          '${Platform.operatingSystemVersion} · '
          'pantalla ${size?.width.round()}×${size?.height.round()} '
          'a ${view?.devicePixelRatio.toStringAsFixed(2)} · '
          '${view?.display.refreshRate.toStringAsFixed(0)} Hz',
    );
    SchedulerBinding.instance.addTimingsCallback(_timings);
    _listenHeld();
    AppLifecycleListener(
      onStateChange: (state) {
        mark('app ${state.name}');
        if (state != AppLifecycleState.resumed) _write();
      },
    );
    _flush = Timer.periodic(const Duration(seconds: 3), (_) => _write());
    _open().ignore();
  }

  static Future<void> _open() async {
    final dir = await timed('carpeta', getApplicationDocumentsDirectory());
    final file = File('${dir.path}/medicion.tsv');
    if (await file.exists() && await file.length() > _maxBytes) {
      await file.delete();
    }
    _file = file;
  }

  /// [work], noting when it's done.
  static Future<T> timed<T>(String what, Future<T> work) {
    if (!enabled) return work;
    return work.whenComplete(() => mark('listo: $what'));
  }

  /// Notes how a frame [was] built (CoreProbe).
  static void ran(String? was) {
    if (!enabled || _origin == 0 || was == null) return;
    _pending.writeln(
      'p\t${_ms(Timeline.now - _origin).toStringAsFixed(1)}\t$was',
    );
  }

  static double _ms(int micros) => micros / 1000;

  static void _timings(List<ui.FrameTiming> timings) {
    for (final t in timings) {
      final at = t.timestampInMicroseconds(ui.FramePhase.vsyncStart);
      _pending.writeln(
        'f\t${_ms(at - _origin).toStringAsFixed(1)}\t'
        '${_ms(t.buildDuration.inMicroseconds).toStringAsFixed(2)}\t'
        '${_ms(t.rasterDuration.inMicroseconds).toStringAsFixed(2)}\t'
        '${_ms(t.totalSpan.inMicroseconds).toStringAsFixed(2)}',
      );
    }
    // Once a session: the frames' clock against the marks', to line them
    // up if the engine counts from elsewhere.
    if (_frames == 0 && timings.isNotEmpty) {
      final done = timings.last.timestampInMicroseconds(
        ui.FramePhase.rasterFinish,
      );
      _pending.writeln(
        'c\t${_ms(Timeline.now - _origin).toStringAsFixed(1)}\t'
        '${_ms(done - _origin).toStringAsFixed(1)}',
      );
    }
    _frames += timings.length;
    frames.value = _frames;
  }

  /// Notes [what] happening now (a page opened, a scroll starting).
  static void mark(String what) {
    if (!enabled || _origin == 0) return;
    _pending.writeln(
      'm\t${_ms(Timeline.now - _origin).toStringAsFixed(1)}\t$what',
    );
  }

  /// What's gathered, out to the file (in order, one write at a time).
  static Future<void> _write() {
    final file = _file;
    if (file == null || _pending.isEmpty) return _writing;
    final text = _pending.toString();
    _pending.clear();
    return _writing = _writing.then(
      (_) => file
          .writeAsString(text, mode: FileMode.append)
          .then((_) {}, onError: (Object _) {}),
    );
  }

  /// The file, with everything gathered so far in it; null if nothing was.
  static Future<File?> file() async {
    await _write();
    final file = _file;
    return file != null && await file.exists() ? file : null;
  }

  /// Starts the file over (this session's header goes again).
  static Future<void> clear() async {
    await _write();
    await _file?.delete().then((_) {}, onError: (Object _) {});
    _frames = 0;
    frames.value = 0;
    _pending.writeln(_header);
    mark('borrada');
  }

  @visibleForTesting
  static void stop() {
    _flush?.cancel();
    _flush = null;
  }
}

class _MeasuredMessenger implements BinaryMessenger {
  _MeasuredMessenger(this._inner);
  final BinaryMessenger _inner;

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    final answer = _inner.send(channel, message);
    if (!FrameLog._opens || answer == null) return answer;
    final from = Timeline.now;
    final what = '$channel ${_method(message)}';
    return answer.then((data) {
      final took = FrameLog._ms(Timeline.now - from);
      if (took > 8) FrameLog.mark('teléfono: $what, ${took.round()} ms');
      return data;
    });
  }

  /// The method's name, from the first bytes of the message.
  static String _method(ByteData? message) {
    if (message == null) return '';
    final bytes = message.buffer.asUint8List(
      message.offsetInBytes,
      math.min(message.lengthInBytes, 60),
    );
    final name = RegExp('[A-Za-z][A-Za-z.#]{2,}');
    return name.stringMatch(String.fromCharCodes(bytes)) ?? '';
  }

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      _inner.setMessageHandler(channel, handler);

  @override
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    ui.PlatformMessageResponseCallback? callback,
  ) =>
      // ignore: deprecated_member_use
      _inner.handlePlatformMessage(channel, data, callback);
}
