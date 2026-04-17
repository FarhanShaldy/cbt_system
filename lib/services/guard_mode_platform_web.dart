// lib/services/guard_mode_platform_web.dart
// Implementasi web menggunakan dart:html
// Hanya di-compile untuk target Flutter Web

// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

class GuardModePlatformImpl {
  static void Function()? _onViolation;
  static html.EventListener? _keydownListener;
  static html.EventListener? _visibilityListener;
  static html.EventListener? _blurListener;
  static html.EventListener? _fullscreenListener;
  static html.EventListener? _beforeUnloadListener;

  // True saat sedang memproses re-enter fullscreen — cegah blur palsu
  static bool _reenteringFullscreen = false;

  static void activate(void Function() onViolation) {
    _onViolation = onViolation;
    _requestFullscreen();
    _setupKeydownBlocking();
    _setupVisibilityDetection();
    _setupBlurDetection();
    _setupFullscreenDetection();
    _setupBeforeUnload();
  }

  static void deactivate() {
    _onViolation = null;
    _exitFullscreen();
    _removeAllListeners();
  }

  static void reenterFullscreen() {
    _reenteringFullscreen = true;
    _requestFullscreen();
    // Reset flag setelah 500ms — cukup untuk fullscreen transition selesai
    Future.delayed(const Duration(milliseconds: 500), () {
      _reenteringFullscreen = false;
    });
  }

  static void _requestFullscreen() {
    try {
      html.document.documentElement?.requestFullscreen();
    } catch (_) {}
  }

  static void _exitFullscreen() {
    try {
      if (html.document.fullscreenElement != null) {
        html.document.exitFullscreen();
      }
    } catch (_) {}
  }

  static void _setupKeydownBlocking() {
    _keydownListener = (html.Event event) {
      if (event is html.KeyboardEvent && _isDangerousShortcut(event)) {
        event.preventDefault();
        event.stopPropagation();
      }
    };
    html.window.addEventListener('keydown', _keydownListener!);
  }

  static bool _isDangerousShortcut(html.KeyboardEvent e) {
    final ctrl = e.ctrlKey || e.metaKey;
    final alt = e.altKey;
    final key = e.key?.toLowerCase() ?? '';
    final code = e.code?.toLowerCase() ?? '';

    if (ctrl && key == 'w') return true;
    if (ctrl && key == 't') return true;
    if (ctrl && key == 'n') return true;
    if (ctrl && key == 'tab') return true;
    if (ctrl && key == 'r') return true;
    if (ctrl && key == 'l') return true;
    if (ctrl && e.shiftKey && key == 'i') return true;
    if (code == 'f5') return true;
    if (code == 'f11') return true;
    if (alt && code == 'f4') return true;
    if (ctrl && code == 'escape') return true;
    // Block standalone Escape — cegah dismiss dialog/modal dalam ujian
    // Catatan: browser tetap keluar fullscreen saat Escape ditekan (tidak bisa dicegah),
    // tapi fullscreenchange listener akan mendeteksi dan merekam pelanggaran.
    if (code == 'escape') return true;
    return false;
  }

  static void _setupVisibilityDetection() {
    _visibilityListener = (html.Event _) {
      if (html.document.visibilityState == 'hidden') {
        _onViolation?.call();
      }
    };
    html.document.addEventListener('visibilitychange', _visibilityListener!);
  }

  static void _setupBlurDetection() {
    _blurListener = (html.Event _) {
      // Abaikan blur saat sedang re-enter fullscreen — ini blur transisional, bukan pelanggaran
      if (_reenteringFullscreen) return;
      _onViolation?.call();
    };
    html.window.addEventListener('blur', _blurListener!);
  }

  static void _setupFullscreenDetection() {
    _fullscreenListener = (html.Event _) {
      if (html.document.fullscreenElement == null) {
        _onViolation?.call();
      }
    };
    html.document.addEventListener('fullscreenchange', _fullscreenListener!);
  }

  static void _setupBeforeUnload() {
    _beforeUnloadListener = (html.Event event) {
      if (event is html.BeforeUnloadEvent) {
        event.returnValue = '';
      }
    };
    html.window.addEventListener('beforeunload', _beforeUnloadListener!);
  }

  static void _removeAllListeners() {
    if (_keydownListener != null) {
      html.window.removeEventListener('keydown', _keydownListener!);
      _keydownListener = null;
    }
    if (_visibilityListener != null) {
      html.document.removeEventListener('visibilitychange', _visibilityListener!);
      _visibilityListener = null;
    }
    if (_blurListener != null) {
      html.window.removeEventListener('blur', _blurListener!);
      _blurListener = null;
    }
    if (_fullscreenListener != null) {
      html.document.removeEventListener('fullscreenchange', _fullscreenListener!);
      _fullscreenListener = null;
    }
    if (_beforeUnloadListener != null) {
      html.window.removeEventListener('beforeunload', _beforeUnloadListener!);
      _beforeUnloadListener = null;
    }
  }
}
