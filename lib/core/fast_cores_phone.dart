import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter/widgets.dart'
    show AppLifecycleListener, visibleForTesting;

typedef _AffinityC = Int32 Function(Int32, Size, Pointer<Uint8>);
typedef _Affinity = int Function(int, int, Pointer<Uint8>);

/// See fast_cores.dart.
abstract final class FastCores {
  /// Bytes of the system's own set of cores: 1024 of them, a bit each.
  static const _setBytes = 128;

  static AppLifecycleListener? _back;
  static String _note = 'sin pedir';

  /// What came of asking, for a measuring build to note.
  static String get note => _note;

  /// Asks for the fast cores for this thread, the one the app runs on, and
  /// again each time it comes back to the front: behind others the phone
  /// gives it other cores, and forgets.
  static void keep() {
    if (!Platform.isAndroid) return;
    take();
    _back ??= AppLifecycleListener(
      onResume: () {
        take();
        // The phone may hand out its cores a little after saying so.
        Timer(const Duration(seconds: 1), take);
      },
    );
  }

  /// This thread to the fast cores, or to any of them; whether it went. A
  /// phone that won't say, or won't do it, goes on as it was.
  static bool take({bool fast = true}) {
    try {
      final speeds = _speeds ??= _read();
      final cores = fast ? fastOf(speeds) : speeds.keys.toSet();
      if (cores.isEmpty) {
        _note = 'todos iguales: $speeds';
        return false;
      }
      final done = _set(cores);
      _note = '${done ? 'en' : 'no dejó'} $cores de $speeds';
      return done;
    } on Object catch (e) {
      _note = 'falló: $e';
      return false;
    }
  }

  static Map<int, int>? _speeds;

  /// Every core's top speed. The phone lists them from 0.
  static Map<int, int> _read() => {
    for (var i = 0; i < Platform.numberOfProcessors; i++)
      i: int.parse(
        File('/sys/devices/system/cpu/cpu$i/cpufreq/cpuinfo_max_freq')
            .readAsStringSync()
            .trim(),
      ),
  };

  /// All but the slowest, as Flutter's own threads have; none when they're
  /// all alike, and there's nothing to choose.
  static Set<int> fastOf(Map<int, int> speeds) {
    if (speeds.isEmpty) return const {};
    final slowest = speeds.values.reduce((a, b) => a < b ? a : b);
    return {
      for (final MapEntry(key: core, value: speed) in speeds.entries)
        if (speed > slowest) core,
    };
  }

  static final _libc = DynamicLibrary.open(
    Platform.isAndroid ? 'libc.so' : 'libc.so.6',
  );
  static final _setAffinity = _libc.lookupFunction<_AffinityC, _Affinity>(
    'sched_setaffinity',
  );
  static final _getAffinity = _libc.lookupFunction<_AffinityC, _Affinity>(
    'sched_getaffinity',
  );
  static final _cores = _libc
      .lookupFunction<
        Pointer<Uint8> Function(Size, Size),
        Pointer<Uint8> Function(int, int)
      >('calloc')(_setBytes, 1);

  static bool _set(Set<int> cores) {
    final bits = _cores.asTypedList(_setBytes)..fillRange(0, _setBytes, 0);
    for (final c in cores) {
      bits[c >> 3] |= 1 << (c & 7);
    }
    // 0: this thread.
    return _setAffinity(0, _setBytes, _cores) == 0;
  }

  /// The cores this thread may run on now.
  @visibleForTesting
  static Set<int> allowed() {
    final bits = _cores.asTypedList(_setBytes)..fillRange(0, _setBytes, 0);
    _getAffinity(0, _setBytes, _cores);
    return {
      for (var c = 0; c < _setBytes * 8; c++)
        if (bits[c >> 3] & (1 << (c & 7)) != 0) c,
    };
  }

  @visibleForTesting
  static bool only(Set<int> cores) => _set(cores);
}

/// On which core each frame was built, how fast it was going and how much of
/// the time the thread really ran: only a measuring build asks.
abstract final class CoreProbe {
  static final _core = FastCores._libc
      .lookupFunction<Int32 Function(), int Function()>(
        'sched_getcpu',
        isLeaf: true,
      );
  static final _clock = FastCores._libc
      .lookupFunction<
        Int32 Function(Int32, Pointer<Int64>),
        int Function(int, Pointer<Int64>)
      >('clock_gettime', isLeaf: true);
  static final _time = FastCores._libc
      .lookupFunction<
        Pointer<Int64> Function(Size, Size),
        Pointer<Int64> Function(int, int)
      >('calloc')(2, 8);

  /// This thread's own running time, in microseconds.
  static int _ran() {
    _clock(3, _time);
    return _time[0] * 1000000 + _time[1] ~/ 1000;
  }

  static int _from = 0;
  static bool _works = true;

  static void begin() {
    if (!_works) return;
    try {
      _from = _ran();
    } on Object {
      _works = false;
    }
  }

  /// `core  MHz  ms running`, or null where the phone won't say.
  static String? end() {
    if (!_works) return null;
    try {
      final ran = _ran() - _from, core = _core();
      final now = File(
        '/sys/devices/system/cpu/cpu$core/cpufreq/scaling_cur_freq',
      ).readAsStringSync().trim();
      return '$core\t${(int.tryParse(now) ?? 0) ~/ 1000}\t'
          '${(ran / 1000).toStringAsFixed(2)}';
    } on Object {
      _works = false;
      return null;
    }
  }
}
