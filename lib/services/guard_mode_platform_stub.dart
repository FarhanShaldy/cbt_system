// lib/services/guard_mode_platform_stub.dart
// Stub no-op untuk platform non-web. Semua method kosong.

class GuardModePlatformImpl {
  static void activate(void Function() onViolation) {}
  static void deactivate() {}
  static void reenterFullscreen() {}
}
