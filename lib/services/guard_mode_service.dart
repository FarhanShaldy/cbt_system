// lib/services/guard_mode_service.dart
// Koordinator utama Guard Mode — platform-aware
// Routing ke web implementation atau Android MethodChannel

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'guard_mode_channel.dart';
import 'guard_mode_platform_stub.dart'
    if (dart.library.html) 'guard_mode_platform_web.dart';

class GuardModeService {
  static bool _isActive = false;
  static bool get isActive => _isActive;

  static final _notifications = FlutterLocalNotificationsPlugin();
  static bool _notificationsInitialized = false;

  static const _alarmId = 9999;
  static const _channelId = 'guard_mode_alarm';

  // ── Aktivasi ────────────────────────────────────────────────

  // Aktifkan Guard Mode.
  // Mobile: panggil startLockTask() → return false jika user BATAL
  // Web: pasang fullscreen + keyboard blocking
  // Return: true jika berhasil aktif, false jika ditolak (mobile saja)
  static Future<bool> activate({
    required void Function() onViolationDetected,
  }) async {
    if (_isActive) return true;
    await _initNotifications();

    if (kIsWeb) {
      GuardModePlatformImpl.activate(onViolationDetected);
      _isActive = true;
      return true;
    } else {
      final success = await GuardModeChannel.startLockTask();
      if (success) {
        _isActive = true;
      }
      return success;
    }
  }

  // Deaktifkan Guard Mode — dipanggil saat ujian selesai
  static Future<void> deactivate() async {
    _isActive = false;
    if (kIsWeb) {
      GuardModePlatformImpl.deactivate();
    } else {
      await GuardModeChannel.stopLockTask();
    }
    await _cancelAlarm();
  }

  // Re-enter fullscreen untuk web (dipanggil dari overlay saat user klik "Kembali")
  static void reenterFullscreen() {
    if (kIsWeb) {
      GuardModePlatformImpl.reenterFullscreen();
    }
  }

  // ── Alarm ────────────────────────────────────────────────────

  // Tampilkan alarm tidak bisa diheningkan di HP siswa
  static Future<void> triggerAlarm() async {
    if (!_isActive || kIsWeb) return;
    await _initNotifications();

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      'Guard Mode Alarm',
      channelDescription: 'Alarm pelanggaran ujian — tidak bisa diheningkan',
      importance: Importance.max,
      priority: Priority.max,
      fullScreenIntent: true,
      playSound: true,
      enableVibration: true,
      ongoing: true,
      autoCancel: false,
    );

    await _notifications.show(
      _alarmId,
      '⚠️ Pelanggaran Ujian',
      'Kamu terdeteksi keluar dari layar ujian. Pengawas telah diberitahu.',
      const NotificationDetails(android: androidDetails),
    );
  }

  // Batalkan alarm — dipanggil saat siswa kembali ke ujian atau sesi diterminasi
  static Future<void> cancelAlarm() async {
    await _cancelAlarm();
  }

  // ── Private ──────────────────────────────────────────────────

  static Future<void> _cancelAlarm() async {
    if (!_notificationsInitialized) return;
    await _notifications.cancel(_alarmId);
  }

  static Future<void> _initNotifications() async {
    if (_notificationsInitialized || kIsWeb) return;

    const androidChannel = AndroidNotificationChannel(
      _channelId,
      'Guard Mode Alarm',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(androidChannel);

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _notifications.initialize(initSettings);
    _notificationsInitialized = true;
  }
}
