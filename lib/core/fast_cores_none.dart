/// Nothing to choose where the app isn't on a phone.
abstract final class FastCores {
  static void keep() {}
  static bool take({bool fast = true}) => false;
  static String get note => '';
}

abstract final class CoreProbe {
  static void begin() {}
  static String? end() => null;
}
