/// The phone's fast cores, for the thread the app is drawn from.
///
/// A phone has slow cores that save battery and fast ones. Flutter asks for
/// the fast ones for the threads that draw, but since it runs the app on the
/// phone's own main thread it no longer asks for that one: the phone may
/// move it to a slow core halfway through an animation, and every frame
/// takes three times as long until it's moved back.
library;

export 'fast_cores_none.dart' if (dart.library.io) 'fast_cores_phone.dart';
