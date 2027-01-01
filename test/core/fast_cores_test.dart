import 'dart:io';

import 'package:constelar/core/fast_cores_phone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los rápidos son todos menos los más lentos', () {
    expect(FastCores.fastOf({0: 1800, 1: 1800, 2: 2400, 3: 2400, 4: 2800}), {
      2,
      3,
      4,
    });
  });

  test('con todos iguales, o sin saberlo, no hay nada que elegir', () {
    expect(FastCores.fastOf({0: 2000, 1: 2000}), isEmpty);
    expect(FastCores.fastOf({}), isEmpty);
  });

  test('el hilo queda en los núcleos pedidos', () {
    final before = FastCores.allowed();
    expect(before, isNotEmpty);
    final one = {before.last};
    expect(FastCores.only(one), isTrue);
    expect(FastCores.allowed(), one);
    expect(FastCores.only(before), isTrue);
    expect(FastCores.allowed(), before);
  }, skip: !Platform.isLinux);

  test('un teléfono que no lo dice sigue igual', () {
    // Here the cores' speed may not be readable at all.
    expect(() => FastCores.take(), returnsNormally);
    expect(FastCores.note, isNotEmpty);
  });

  test('cada cuadro dice cuánto corrió el hilo', () {
    CoreProbe.begin();
    expect(() => CoreProbe.end(), returnsNormally);
  }, skip: !Platform.isLinux);
}
