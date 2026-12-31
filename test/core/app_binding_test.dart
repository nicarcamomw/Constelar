import 'package:constelar/core/app_binding.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone: what it was asked, and what each channel answers.
class _Phone extends Fake implements BinaryMessenger {
  _Phone(this.answers);
  final Map<String, Object?> answers;
  final asked = <String>[];

  @override
  Future<ByteData?>? send(String channel, ByteData? message) async {
    const codec = StandardMethodCodec();
    asked.add('$channel ${codec.decodeMethodCall(message).method}');
    if (!answers.containsKey(channel)) return null;
    return codec.encodeSuccessEnvelope(answers[channel]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const flutters = TextActionsMessenger.flutters;
  const ours = TextActionsMessenger.ours;
  const query = 'ProcessText.queryTextActions';

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  MethodChannel over(_Phone phone) => MethodChannel(
    flutters,
    const StandardMethodCodec(),
    TextActionsMessenger(phone),
  );

  test('asked once, on our side, however many boxes there are', () async {
    final phone = _Phone({
      ours: {'t.Traducir': 'Traducir'},
    });
    final channel = over(phone);
    final all = await Future.wait([
      for (var i = 0; i < 4; i++) channel.invokeMethod<Object?>(query),
    ]);
    expect(all, everyElement({'t.Traducir': 'Traducir'}));
    expect(phone.asked, ['$ours query']);
    debugDefaultTargetPlatformOverride = null;
  });

  test("with nobody on our side, Flutter's own answer", () async {
    final phone = _Phone({
      flutters: {'a': 'A'},
    });
    expect(await over(phone).invokeMethod<Object?>(query), {'a': 'A'});
    expect(phone.asked, ['$ours query', '$flutters $query']);
    debugDefaultTargetPlatformOverride = null;
  });

  test('one chosen: Flutter looks them up first, then opens it', () async {
    final phone = _Phone({flutters: 'hola'});
    const act = 'ProcessText.processTextAction';
    expect(
      await over(phone).invokeMethod<String>(act, ['t', 'hello', false]),
      'hola',
    );
    expect(phone.asked, ['$flutters $query', '$flutters $act']);
    debugDefaultTargetPlatformOverride = null;
  });
}
